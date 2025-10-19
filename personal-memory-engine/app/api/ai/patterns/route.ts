/**
 * AI Pattern Detection API
 * Analyzes clipboard entries to find patterns
 */

import { NextRequest, NextResponse } from 'next/server';
import { PrismaClient } from '@prisma/client';
import { getAIService } from '../../../../services/ai-service';

const prisma = new PrismaClient();
const aiService = getAIService();

/**
 * POST /api/ai/patterns
 * Detect patterns from clipboard entries
 */
export async function POST(request: NextRequest) {
  try {
    const body = await request.json();
    const { userId = 'default-user', entryIds } = body;

    if (!entryIds || !Array.isArray(entryIds)) {
      return NextResponse.json(
        { error: 'entryIds array required' },
        { status: 400 }
      );
    }

    // Fetch clipboard entries
    const entries = await prisma.clipboardEntry.findMany({
      where: {
        userId,
        id: { in: entryIds },
      },
      select: {
        id: true,
        content: true,
        contentType: true,
        detectedLanguage: true,
      },
    });

    if (entries.length < 2) {
      return NextResponse.json(
        { error: 'At least 2 entries required for pattern detection' },
        { status: 400 }
      );
    }

    // Detect pattern using AI
    const pattern = await aiService.detectPattern(
      entries.map(e => e.content)
    );

    if (!pattern) {
      return NextResponse.json(
        { message: 'No pattern detected' },
        { status: 200 }
      );
    }

    // Save pattern to database
    const savedPattern = await prisma.clipboardPattern.create({
      data: {
        userId,
        patternType: 'repetitive-copy',
        description: pattern.description,
        template: pattern.template,
        occurrences: pattern.occurrences,
        firstSeen: entries[0].createdAt,
        lastSeen: entries[entries.length - 1].createdAt,
        suggestedAction: 'create-snippet',
      },
    });

    // Link entries to pattern
    await Promise.all(
      entries.map(entry =>
        prisma.clipboardPatternRelation.create({
          data: {
            clipboardId: entry.id,
            patternId: savedPattern.id,
            relevance: pattern.confidence,
          },
        })
      )
    );

    return NextResponse.json({
      pattern: savedPattern,
      variables: pattern.variables,
      confidence: pattern.confidence,
    });
  } catch (error) {
    console.error('Error detecting pattern:', error);
    return NextResponse.json(
      { error: 'Internal server error' },
      { status: 500 }
    );
  }
}

/**
 * GET /api/ai/patterns
 * Get detected patterns for user
 */
export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const userId = searchParams.get('userId') || 'default-user';

    const patterns = await prisma.clipboardPattern.findMany({
      where: {
        userId,
        actionTaken: false, // Only show patterns not yet acted on
      },
      orderBy: {
        occurrences: 'desc',
      },
      include: {
        clipboardEntries: {
          include: {
            clipboard: {
              select: {
                content: true,
                createdAt: true,
              },
            },
          },
          take: 3, // Sample entries
        },
      },
    });

    return NextResponse.json({ patterns });
  } catch (error) {
    console.error('Error fetching patterns:', error);
    return NextResponse.json(
      { error: 'Internal server error' },
      { status: 500 }
    );
  }
}
