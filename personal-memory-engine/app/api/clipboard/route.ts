/**
 * Clipboard API Routes
 * Handle clipboard entry creation, retrieval, and search
 */

import { NextRequest, NextResponse } from 'next/server';
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

/**
 * POST /api/clipboard
 * Create a new clipboard entry
 */
export async function POST(request: NextRequest) {
  try {
    const body = await request.json();

    const {
      userId = 'default-user',
      content,
      contentHash,
      contentType,
      detectedLanguage,
      size,
      charCount,
      wordCount,
      lineCount,
      appSource,
      containsSensitive,
      securityRisk,
    } = body;

    // Validation
    if (!content || !contentHash) {
      return NextResponse.json(
        { error: 'Content and contentHash are required' },
        { status: 400 }
      );
    }

    // Check for duplicate (same hash within last hour)
    const recentDuplicate = await prisma.clipboardEntry.findFirst({
      where: {
        userId,
        contentHash,
        createdAt: {
          gte: new Date(Date.now() - 60 * 60 * 1000), // Last hour
        },
      },
    });

    if (recentDuplicate) {
      // Update copy count instead of creating new entry
      const updated = await prisma.clipboardEntry.update({
        where: { id: recentDuplicate.id },
        data: {
          copyCount: { increment: 1 },
          updatedAt: new Date(),
        },
      });

      return NextResponse.json({
        entry: updated,
        isDuplicate: true,
      });
    }

    // Create new entry
    const entry = await prisma.clipboardEntry.create({
      data: {
        userId,
        content,
        contentHash,
        contentType,
        detectedLanguage,
        size,
        charCount,
        wordCount,
        lineCount,
        appSource,
        containsSensitive,
        securityRisk,
      },
    });

    // Check if this is repetitive (same hash exists 3+ times)
    const totalCopies = await prisma.clipboardEntry.count({
      where: {
        userId,
        contentHash,
      },
    });

    if (totalCopies >= 3) {
      // Mark as repetitive
      await prisma.clipboardEntry.updateMany({
        where: {
          userId,
          contentHash,
        },
        data: {
          isRepetitive: true,
        },
      });

      // TODO: Trigger snippet suggestion
      console.log(`📌 Repetitive clipboard detected: ${contentHash.substring(0, 8)}... (${totalCopies} times)`);
    }

    return NextResponse.json({ entry, isDuplicate: false }, { status: 201 });
  } catch (error) {
    console.error('Error creating clipboard entry:', error);
    return NextResponse.json(
      { error: 'Internal server error' },
      { status: 500 }
    );
  }
}

/**
 * GET /api/clipboard
 * Retrieve clipboard history with filtering and search
 */
export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);

    const userId = searchParams.get('userId') || 'default-user';
    const search = searchParams.get('search');
    const contentType = searchParams.get('type');
    const language = searchParams.get('language');
    const sensitive = searchParams.get('sensitive');
    const repetitive = searchParams.get('repetitive');
    const limit = parseInt(searchParams.get('limit') || '50');
    const offset = parseInt(searchParams.get('offset') || '0');

    // Build where clause
    const where: any = { userId };

    if (search) {
      where.content = {
        contains: search,
        mode: 'insensitive',
      };
    }

    if (contentType) {
      where.contentType = contentType;
    }

    if (language) {
      where.detectedLanguage = language;
    }

    if (sensitive === 'true') {
      where.containsSensitive = true;
    }

    if (repetitive === 'true') {
      where.isRepetitive = true;
    }

    // Fetch entries
    const [entries, total] = await Promise.all([
      prisma.clipboardEntry.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        take: limit,
        skip: offset,
        select: {
          id: true,
          content: true,
          contentType: true,
          detectedLanguage: true,
          charCount: true,
          copyCount: true,
          pasteCount: true,
          isRepetitive: true,
          containsSensitive: true,
          securityRisk: true,
          appSource: true,
          createdAt: true,
          lastPastedAt: true,
        },
      }),
      prisma.clipboardEntry.count({ where }),
    ]);

    // Get stats
    const stats = await prisma.clipboardEntry.groupBy({
      by: ['contentType'],
      where: { userId },
      _count: {
        id: true,
      },
    });

    return NextResponse.json({
      entries,
      total,
      limit,
      offset,
      stats: stats.map(s => ({
        type: s.contentType,
        count: s._count.id,
      })),
    });
  } catch (error) {
    console.error('Error fetching clipboard entries:', error);
    return NextResponse.json(
      { error: 'Internal server error' },
      { status: 500 }
    );
  }
}

/**
 * DELETE /api/clipboard
 * Delete old clipboard entries (cleanup)
 */
export async function DELETE(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const userId = searchParams.get('userId') || 'default-user';
    const olderThan = searchParams.get('olderThan'); // Days

    if (!olderThan) {
      return NextResponse.json(
        { error: 'olderThan parameter required (days)' },
        { status: 400 }
      );
    }

    const cutoffDate = new Date();
    cutoffDate.setDate(cutoffDate.getDate() - parseInt(olderThan));

    const result = await prisma.clipboardEntry.deleteMany({
      where: {
        userId,
        createdAt: {
          lt: cutoffDate,
        },
        // Don't delete pinned or converted to snippets
        suggestedSnippet: false,
      },
    });

    return NextResponse.json({
      deleted: result.count,
      cutoffDate,
    });
  } catch (error) {
    console.error('Error deleting clipboard entries:', error);
    return NextResponse.json(
      { error: 'Internal server error' },
      { status: 500 }
    );
  }
}
