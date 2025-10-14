import { NextRequest, NextResponse } from 'next/server';
import { getDKRService } from '@/lib/dkr/service';

/**
 * GET /api/dkr/knowledge-units/:snippetId
 * Get knowledge units for a snippet
 */
export async function GET(
  req: NextRequest,
  { params }: { params: { snippetId: string } }
) {
  try {
    const { snippetId } = params;

    const service = getDKRService();
    const kus = await service.getKnowledgeUnits(snippetId);

    return NextResponse.json({
      success: true,
      data: kus,
      count: kus.length,
    });
  } catch (error) {
    return NextResponse.json(
      {
        error: 'Failed to get knowledge units',
        message: (error as Error).message,
      },
      { status: 500 }
    );
  }
}
