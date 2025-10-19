/**
 * AI-Powered Search API
 * Natural language search through clipboard history
 */

import { NextRequest, NextResponse } from 'next/server';
import { PrismaClient } from '@prisma/client';
import { getAIService } from '../../../../services/ai-service';

const prisma = new PrismaClient();
const aiService = getAIService();

/**
 * POST /api/ai/search
 * Semantic search through clipboard entries
 */
export async function POST(request: NextRequest) {
  try {
    const body = await request.json();
    const { userId = 'default-user', query, limit = 20 } = body;

    if (!query) {
      return NextResponse.json(
        { error: 'query required' },
        { status: 400 }
      );
    }

    // Get recent clipboard entries
    const entries = await prisma.clipboardEntry.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: 500, // Search last 500 entries
      select: {
        id: true,
        content: true,
        contentType: true,
        detectedLanguage: true,
        createdAt: true,
        copyCount: true,
        isRepetitive: true,
      },
    });

    // Perform semantic search
    const results = await aiService.semanticSearch(query, entries);

    // Get top results
    const topResults = results.slice(0, limit);

    // Fetch full entry data
    const entryData = await prisma.clipboardEntry.findMany({
      where: {
        id: { in: topResults.map(r => r.id) },
      },
    });

    // Merge relevance scores
    const rankedResults = topResults.map(result => {
      const entry = entryData.find(e => e.id === result.id);
      return {
        ...entry,
        relevance: result.relevance,
        explanation: result.explanation,
      };
    });

    return NextResponse.json({
      query,
      results: rankedResults,
      total: results.length,
    });
  } catch (error) {
    console.error('Error performing semantic search:', error);
    return NextResponse.json(
      { error: 'Internal server error' },
      { status: 500 }
    );
  }
}
