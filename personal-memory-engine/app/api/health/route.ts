/**
 * Health Check API
 * Simple endpoint to verify API is running
 */

import { NextRequest, NextResponse } from 'next/server';

export async function GET(request: NextRequest) {
  return NextResponse.json({
    status: 'ok',
    timestamp: new Date().toISOString(),
    service: 'ClipMind API',
    version: '1.0.0-beta',
  });
}
