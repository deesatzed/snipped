import { NextRequest, NextResponse } from 'next/server';
import { getDKRClient } from '@/lib/dkr/client';
import { z } from 'zod';

const SemanticSearchRequestSchema = z.object({
  query: z.string().min(1),
});

/**
 * POST /api/search/semantic
 * Perform semantic search using DKR
 */
export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    const { query } = SemanticSearchRequestSchema.parse(body);

    const client = getDKRClient();
    
    // Check if DKR service is available
    const isAvailable = await client.isAvailable();
    if (!isAvailable) {
      return NextResponse.json(
        {
          error: 'DKR service unavailable',
          message: 'Semantic search is temporarily unavailable. Please try keyword search.',
        },
        { status: 503 }
      );
    }

    const results = await client.query(query);

    return NextResponse.json({
      success: true,
      data: {
        answer: results.answer,
        citations: results.citations,
        confidence: results.confidence,
        metadata: results.metadata,
      },
    });
  } catch (error) {
    if (error instanceof z.ZodError) {
      return NextResponse.json(
        { error: 'Invalid request', details: error.errors },
        { status: 400 }
      );
    }

    return NextResponse.json(
      {
        error: 'Search failed',
        message: (error as Error).message,
      },
      { status: 500 }
    );
  }
}
