import { prisma } from '@/lib/prisma';
import { Snippet, KnowledgeUnit, DKRSyncStatus } from '@prisma/client';
import { getDKRClient } from './client';
import { TSQLConverter } from './tsql-converter';
import { DKRKnowledgeUnit } from './types';

export interface DKRIngestionResult {
  success: boolean;
  kuCount: number;
  entityCount: number;
  relationCount: number;
  avgConfidence: number;
  errors: string[];
}

export class DKRService {
  private client = getDKRClient();

  /**
   * Ingest a snippet into DKR and store extracted KUs
   */
  async ingestSnippet(snippetId: string): Promise<DKRIngestionResult> {
    try {
      // 1. Fetch snippet
      const snippet = await prisma.snippet.findUnique({
        where: { id: snippetId },
      });

      if (!snippet) {
        throw new Error(`Snippet ${snippetId} not found`);
      }

      // 2. Update sync status to processing
      await this.updateSyncStatus(snippetId, 'processing');

      // 3. Convert to DKR format
      const dkrRequest = TSQLConverter.snippetToDKRFormat(snippet);

      // 4. Send to DKR service
      const response = await this.client.ingest(dkrRequest);

      // 5. Store knowledge units
      const kus = await this.storeKnowledgeUnits(snippetId, response.knowledge_units);

      // 6. Calculate metrics
      const avgConfidence =
        kus.reduce((sum, ku) => sum + ku.confidence, 0) / (kus.length || 1);

      // 7. Update sync status to completed
      await this.updateSyncStatus(snippetId, 'completed', {
        kuCount: response.ku_count,
        entityCount: response.entity_count,
        relationCount: response.relation_count,
        avgConfidence,
      });

      return {
        success: true,
        kuCount: response.ku_count,
        entityCount: response.entity_count,
        relationCount: response.relation_count,
        avgConfidence,
        errors: response.errors || [],
      };
    } catch (error) {
      // Update sync status to failed
      await this.updateSyncStatus(snippetId, 'failed', {
        errorMessage: (error as Error).message,
      });

      return {
        success: false,
        kuCount: 0,
        entityCount: 0,
        relationCount: 0,
        avgConfidence: 0,
        errors: [(error as Error).message],
      };
    }
  }

  /**
   * Store knowledge units in database
   */
  private async storeKnowledgeUnits(
    snippetId: string,
    dkrKUs: DKRKnowledgeUnit[]
  ): Promise<KnowledgeUnit[]> {
    const kus: KnowledgeUnit[] = [];

    for (const dkrKU of dkrKUs) {
      const ku = await prisma.knowledgeUnit.create({
        data: {
          snippetId,
          kuId: dkrKU.id,
          category: dkrKU.category,
          content: dkrKU.content.text,
          evidence: dkrKU.evidence,
          entities: dkrKU.entities,
          relations: dkrKU.relations,
          confidence: dkrKU.confidence,
        },
      });
      kus.push(ku);
    }

    return kus;
  }

  /**
   * Update DKR sync status
   */
  private async updateSyncStatus(
    snippetId: string,
    status: string,
    data?: {
      kuCount?: number;
      entityCount?: number;
      relationCount?: number;
      avgConfidence?: number;
      errorMessage?: string;
    }
  ): Promise<DKRSyncStatus> {
    return prisma.dKRSyncStatus.upsert({
      where: { snippetId },
      create: {
        snippetId,
        status,
        kuCount: data?.kuCount || 0,
        entityCount: data?.entityCount || 0,
        relationCount: data?.relationCount || 0,
        avgConfidence: data?.avgConfidence,
        errorMessage: data?.errorMessage,
        lastSyncedAt: status === 'completed' ? new Date() : null,
      },
      update: {
        status,
        kuCount: data?.kuCount,
        entityCount: data?.entityCount,
        relationCount: data?.relationCount,
        avgConfidence: data?.avgConfidence,
        errorMessage: data?.errorMessage,
        lastSyncedAt: status === 'completed' ? new Date() : null,
      },
    });
  }

  /**
   * Get knowledge units for a snippet
   */
  async getKnowledgeUnits(snippetId: string): Promise<KnowledgeUnit[]> {
    return prisma.knowledgeUnit.findMany({
      where: { snippetId },
      orderBy: { confidence: 'desc' },
    });
  }

  /**
   * Get DKR sync status for a snippet
   */
  async getSyncStatus(snippetId: string): Promise<DKRSyncStatus | null> {
    return prisma.dKRSyncStatus.findUnique({
      where: { snippetId },
    });
  }

  /**
   * Sync all pending snippets
   */
  async syncAllPending(): Promise<{
    total: number;
    succeeded: number;
    failed: number;
  }> {
    // Find all snippets without sync status or with failed status
    const snippets = await prisma.snippet.findMany({
      where: {
        OR: [
          { dkrSyncStatus: null },
          { dkrSyncStatus: { status: 'failed' } },
        ],
      },
      take: 10, // Process in batches of 10
    });

    let succeeded = 0;
    let failed = 0;

    for (const snippet of snippets) {
      const result = await this.ingestSnippet(snippet.id);
      if (result.success) {
        succeeded++;
      } else {
        failed++;
      }
    }

    return {
      total: snippets.length,
      succeeded,
      failed,
    };
  }

  /**
   * Search knowledge units by query
   */
  async searchKnowledgeUnits(query: string, limit = 10): Promise<KnowledgeUnit[]> {
    // Simple text search for now
    // TODO: Integrate with DKR semantic search
    return prisma.knowledgeUnit.findMany({
      where: {
        OR: [
          { content: { contains: query, mode: 'insensitive' } },
          { category: { contains: query, mode: 'insensitive' } },
        ],
      },
      orderBy: { confidence: 'desc' },
      take: limit,
    });
  }

  /**
   * Get statistics about DKR integration
   */
  async getStatistics(): Promise<{
    totalSnippets: number;
    syncedSnippets: number;
    pendingSnippets: number;
    failedSnippets: number;
    totalKUs: number;
    avgConfidence: number;
  }> {
    const [
      totalSnippets,
      syncedSnippets,
      pendingSnippets,
      failedSnippets,
      totalKUs,
      avgConfidenceResult,
    ] = await Promise.all([
      prisma.snippet.count(),
      prisma.dKRSyncStatus.count({ where: { status: 'completed' } }),
      prisma.dKRSyncStatus.count({ where: { status: 'pending' } }),
      prisma.dKRSyncStatus.count({ where: { status: 'failed' } }),
      prisma.knowledgeUnit.count(),
      prisma.knowledgeUnit.aggregate({ _avg: { confidence: true } }),
    ]);

    return {
      totalSnippets,
      syncedSnippets,
      pendingSnippets,
      failedSnippets,
      totalKUs,
      avgConfidence: avgConfidenceResult._avg.confidence || 0,
    };
  }

  /**
   * Check if DKR service is available
   */
  async checkHealth(): Promise<boolean> {
    return this.client.isAvailable();
  }
}

// Singleton instance
let dkrServiceInstance: DKRService | null = null;

export function getDKRService(): DKRService {
  if (!dkrServiceInstance) {
    dkrServiceInstance = new DKRService();
  }
  return dkrServiceInstance;
}
