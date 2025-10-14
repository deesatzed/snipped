import { NextRequest, NextResponse } from 'next/server';
import { getDKRService } from '@/lib/dkr/service';

/**
 * POST /api/dkr/sync
 * Sync all pending snippets with DKR
 */
export async function POST(req: NextRequest) {
  try {
    const service = getDKRService();
    const result = await service.syncAllPending();

    return NextResponse.json({
      success: true,
      data: result,
    });
  } catch (error) {
    return NextResponse.json(
      {
        error: 'Sync failed',
        message: (error as Error).message,
      },
      { status: 500 }
    );
  }
}
