import { PrismaClient } from '@prisma/client';
import { promises as fs } from 'fs';
import path from 'path';
import { logDebug, logError } from '@/lib/logger';

const prisma = new PrismaClient();

export interface SnippetCreateData {
  title: string;
  content: string;
  fileName?: string;
  fileSize?: number;
  sqlDialect?: string;
  analysisStatus?: string;
  purpose?: string;
  complexity?: string;
  uploadedAt?: Date;
  lastViewed?: Date;
  viewCount?: number;
}

export interface SearchOptions {
  searchTerm?: string;
  category?: string;
  complexity?: string;
  sortBy?: string;
  sortOrder?: 'asc' | 'desc';
  skip?: number;
  take?: number;
}

export interface ExportData {
  snippets: any[];
  categories: any[];
  tags: any[];
  configuration: any[];
  exportedAt: string;
  version: string;
}

class StorageManager {
  private uploadsDir = path.join(process.cwd(), 'uploads');

  async initialize() {
    try {
      // Ensure uploads directory exists
      await fs.mkdir(this.uploadsDir, { recursive: true });
      logDebug('Storage initialized', { uploadsDir: this.uploadsDir });
    } catch (error) {
      logError(error, { msg: 'Failed to initialize storage' });
      throw error;
    }
  }

  async saveFile(file: File): Promise<string> {
    const timestamp = Date.now();
    const extension = path.extname(file.name);
    const baseName = path.basename(file.name, extension);
    const fileName = `${timestamp}_${baseName}${extension}`;
    const filePath = path.join(this.uploadsDir, fileName);

    try {
      const buffer = Buffer.from(await file.arrayBuffer());
      await fs.writeFile(filePath, buffer);
      logDebug('File saved', { fileName, filePath, size: buffer.length });
      return fileName;
    } catch (error) {
      logError(error, { msg: 'Failed to save file', fileName });
      throw new Error('Failed to save uploaded file');
    }
  }

  async createSnippet(data: SnippetCreateData) {
    try {
      const snippet = await prisma.snippets.create({
        data: {
          title: data.title,
          content: data.content,
          fileName: data.fileName,
          fileSize: data.fileSize,
          sqlDialect: data.sqlDialect || 'SQL Server 2014',
          analysisStatus: data.analysisStatus || 'pending',
          uploadedAt: data.uploadedAt || new Date(),
          lastViewed: data.lastViewed || new Date(),
          viewCount: data.viewCount || 0,
        },
      });

      logDebug('Snippet created', { id: snippet.id, title: snippet.title });
      return snippet;
    } catch (error) {
      logError(error, { msg: 'Failed to create snippet', data });
      throw new Error('Failed to create snippet');
    }
  }

  async searchSnippets(options: SearchOptions) {
    try {
      const where: any = {};

      if (options.searchTerm) {
        where.OR = [
          { title: { contains: options.searchTerm, mode: 'insensitive' } },
          { content: { contains: options.searchTerm, mode: 'insensitive' } },
          { purpose: { contains: options.searchTerm, mode: 'insensitive' } },
        ];
      }

      if (options.category) {
        where.categories = {
          some: {
            category: {
              name: { contains: options.category, mode: 'insensitive' }
            }
          }
        };
      }

      if (options.complexity) {
        where.complexity = options.complexity;
      }

      const orderBy: any = {};
      const sortBy = options.sortBy || 'createdAt';
      const sortOrder = options.sortOrder || 'desc';

      if (sortBy === 'viewCount') {
        orderBy.viewCount = sortOrder;
      } else if (sortBy === 'title') {
        orderBy.title = sortOrder;
      } else {
        orderBy.uploadedAt = sortOrder;
      }

      const snippets = await prisma.snippets.findMany({
        where,
        include: {
          snippet_categories: {
            include: { categories: true }
          },
          snippet_tags: {
            include: { tags: true }
          }
        },
        orderBy,
        skip: options.skip,
        take: options.take ? Math.min(options.take, 100) : undefined, // Cap at 100
      });

      logDebug('Snippets searched', { count: snippets.length, options });
      return snippets;
    } catch (error) {
      logError(error, { msg: 'Failed to search snippets', options });
      throw new Error('Failed to search snippets');
    }
  }

  async getSnippet(id: string) {
    try {
      const snippet = await prisma.snippets.findUnique({
        where: { id },
        include: {
          snippet_categories: {
            include: { categories: true }
          },
          snippet_tags: {
            include: { tags: true }
          }
        }
      });

      if (snippet) {
        // Increment view count
        await prisma.snippets.update({
          where: { id },
          data: {
            viewCount: { increment: 1 },
            lastViewed: new Date()
          }
        });
      }

      return snippet;
    } catch (error) {
      logError(error, { msg: 'Failed to get snippet', id });
      throw new Error('Failed to get snippet');
    }
  }

  async updateSnippet(id: string, data: Partial<SnippetCreateData>) {
    try {
      const snippet = await prisma.snippets.update({
        where: { id },
        data,
      });

      logDebug('Snippet updated', { id, data });
      return snippet;
    } catch (error) {
      logError(error, { msg: 'Failed to update snippet', id, data });
      throw new Error('Failed to update snippet');
    }
  }

  async deleteSnippet(id: string) {
    try {
      await prisma.snippets.delete({
        where: { id },
      });

      logDebug('Snippet deleted', { id });
      return true;
    } catch (error) {
      logError(error, { msg: 'Failed to delete snippet', id });
      throw new Error('Failed to delete snippet');
    }
  }

  async getCategories() {
    try {
      const categories = await prisma.category.findMany({
        include: {
          _count: {
            select: { snippets: true }
          }
        },
        orderBy: { name: 'asc' }
      });

      return categories;
    } catch (error) {
      logError(error, { msg: 'Failed to get categories' });
      throw new Error('Failed to get categories');
    }
  }

  async getTags() {
    try {
      const tags = await prisma.tag.findMany({
        include: {
          _count: {
            select: { snippets: true }
          }
        },
        orderBy: { name: 'asc' }
      });

      return tags;
    } catch (error) {
      logError(error, { msg: 'Failed to get tags' });
      throw new Error('Failed to get tags');
    }
  }

  async createCategory(data: { name: string; description?: string; color?: string; icon?: string; isSystem?: boolean }) {
    try {
      const category = await prisma.category.create({
        data: {
          name: data.name,
          description: data.description,
          color: data.color || '#3B82F6',
          icon: data.icon || 'code'
        }
      });

      logDebug('Category created', { id: category.id, name: category.name });
      return category;
    } catch (error) {
      logError(error, { msg: 'Failed to create category', data });
      throw new Error('Failed to create category');
    }
  }

  async addSnippetCategory(snippetId: string, categoryId: string, confidence?: number) {
    try {
      await prisma.snippetsCategory.create({
        data: {
          snippetId,
          categoryId
        }
      });

      logDebug('Snippet category added', { snippetId, categoryId });
    } catch (error) {
      // Ignore duplicate errors
      if ((error as any).code === 'P2002') {
        logDebug('Snippet category already exists', { snippetId, categoryId });
        return;
      }
      logError(error, { msg: 'Failed to add snippet category', snippetId, categoryId });
      throw new Error('Failed to add snippet category');
    }
  }

  async addSnippetTag(snippetId: string, tagId: string, confidence?: number) {
    try {
      await prisma.snippetsTag.create({
        data: {
          snippetId,
          tagId
        }
      });

      logDebug('Snippet tag added', { snippetId, tagId });
    } catch (error) {
      // Ignore duplicate errors
      if ((error as any).code === 'P2002') {
        logDebug('Snippet tag already exists', { snippetId, tagId });
        return;
      }
      logError(error, { msg: 'Failed to add snippet tag', snippetId, tagId });
      throw new Error('Failed to add snippet tag');
    }
  }

  async createTag(data: { name: string; description?: string; color?: string; confidence?: number }) {
    try {
      const tag = await prisma.tag.create({
        data: {
          name: data.name,
          description: data.description,
          color: data.color || '#10B981',
          confidence: data.confidence
        }
      });

      logDebug('Tag created', { id: tag.id, name: tag.name });
      return tag;
    } catch (error) {
      logError(error, { msg: 'Failed to create tag', data });
      throw new Error('Failed to create tag');
    }
  }

  // Export/Import methods for backup/restore
  async exportData() {
    try {
      const snippets = await prisma.snippets.findMany({
        include: {
          snippet_categories: { include: { categories: true } },
          snippet_tags: { include: { tags: true } }
        }
      });
      const categories = await prisma.categories.findMany();
      const tags = await prisma.tags.findMany();
      // Note: configuration table doesn't exist in current schema
      const config: any[] = [];

      return {
        snippets,
        categories,
        tags,
        configuration: config,
        exportedAt: new Date().toISOString(),
        version: '1.0'
      };
    } catch (error) {
      logError(error, { msg: 'Failed to export data' });
      throw new Error('Failed to export data');
    }
  }

  async importData(data: any) {
    try {
      // TODO: Implement proper import with validation
      logDebug('Import data called', { hasSnippets: !!data.snippets });
      throw new Error('Import functionality not yet implemented');
    } catch (error) {
      logError(error, { msg: 'Failed to import data' });
      throw new Error('Failed to import data');
    }
  }

  // Cleanup method for graceful shutdown
  async disconnect() {
    await prisma.$disconnect();
    logDebug('Storage disconnected');
  }
}

// Singleton instance
let storageManager: StorageManager | null = null;

export async function getStorageManager(): Promise<StorageManager> {
  if (!storageManager) {
    storageManager = new StorageManager();
    await storageManager.initialize();
  }
  return storageManager;
}

export { prisma, StorageManager };
