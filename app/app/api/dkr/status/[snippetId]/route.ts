import { NextRequest, NextResponse } from 'next/server';
import { getDKRService } from '@/lib/dkr/service';

/**
 * GET /api/dkr/status/:snippetId
 * Get DKR sync status for a snippet
 */
export async function GET(
  req: NextRequest,
  { params }: { params: { snippetId: string } }
) {
  try {
    const { snippetId } = params;

    const service = getDKRService();
    const status = await service.getSyncStatus(snippetId);

    if (!status) {
      return NextResponse.json(
        { error: 'Sync status not found' },
        { status: 404 }
      );
    }

    return NextResponse.json({
      success: true,
      data: status,
    });
  } catch (error) {
    return NextResponse.json(
      {
        error: 'Failed to get status',
        message: (error as Error).message,
      },
      { status: 500 }
    );
  }
}
