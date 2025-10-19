/**
 * Health check endpoint for Docker and monitoring
 */

import { NextRequest, NextResponse } from 'next/server';
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

export async function GET(request: NextRequest) {
  const startTime = Date.now();
  
  const health = {
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
    environment: process.env.NODE_ENV || 'development',
    version: process.env.npm_package_version || '0.1.0',
    checks: {
      database: 'unknown',
      openai: 'unknown',
      memory: 'unknown'
    }
  };

  try {
    // Check database connection
    try {
      await prisma.$queryRaw`SELECT 1`;
      health.checks.database = 'healthy';
    } catch (error) {
      health.checks.database = 'unhealthy';
      health.status = 'degraded';
    }

    // Check OpenAI API key is configured
    if (process.env.OPENAI_API_KEY) {
      health.checks.openai = 'configured';
    } else {
      health.checks.openai = 'not_configured';
      health.status = 'degraded';
    }

    // Check memory usage
    const memUsage = process.memoryUsage();
    const memUsageMB = {
      rss: Math.round(memUsage.rss / 1024 / 1024),
      heapTotal: Math.round(memUsage.heapTotal / 1024 / 1024),
      heapUsed: Math.round(memUsage.heapUsed / 1024 / 1024),
      external: Math.round(memUsage.external / 1024 / 1024)
    };

    if (memUsageMB.heapUsed < 1024) {
      health.checks.memory = 'healthy';
    } else {
      health.checks.memory = 'high';
      health.status = 'degraded';
    }

    const responseTime = Date.now() - startTime;

    return NextResponse.json({
      ...health,
      responseTime: `${responseTime}ms`,
      memory: memUsageMB
    }, {
      status: health.status === 'healthy' ? 200 : 503
    });

  } catch (error) {
    return NextResponse.json({
      status: 'unhealthy',
      timestamp: new Date().toISOString(),
      error: error instanceof Error ? error.message : 'Unknown error',
      checks: health.checks
    }, {
      status: 503
    });
  } finally {
    await prisma.$disconnect();
  }
}
