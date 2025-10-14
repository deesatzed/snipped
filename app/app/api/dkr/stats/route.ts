import { NextRequest, NextResponse } from 'next/server';
import { getDKRService } from '@/lib/dkr/service';

/**
 * GET /api/dkr/stats
 * Get DKR integration statistics
 */
export async function GET(req: NextRequest) {
  try {
    const service = getDKRService();
    const stats = await service.getStatistics();

    return NextResponse.json({
      success: true,
      data: stats,
    });
  } catch (error) {
    return NextResponse.json(
      {
        error: 'Failed to get statistics',
        message: (error as Error).message,
      },
      { status: 500 }
    );
  }
}
