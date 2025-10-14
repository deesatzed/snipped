import { NextRequest, NextResponse } from 'next/server';
import { getDKRService } from '@/lib/dkr/service';
import { z } from 'zod';

const IngestRequestSchema = z.object({
  snippetId: z.string(),
});

/**
 * POST /api/dkr/ingest
 * Ingest a snippet into DKR for knowledge extraction
 */
export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    const { snippetId } = IngestRequestSchema.parse(body);

    const service = getDKRService();
    const result = await service.ingestSnippet(snippetId);

    if (!result.success) {
      return NextResponse.json(
        {
          error: 'Ingestion failed',
          details: result.errors,
        },
        { status: 500 }
      );
    }

    return NextResponse.json({
      success: true,
      data: {
        kuCount: result.kuCount,
        entityCount: result.entityCount,
        relationCount: result.relationCount,
        avgConfidence: result.avgConfidence,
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
        error: 'Internal server error',
        message: (error as Error).message,
      },
      { status: 500 }
    );
  }
}
