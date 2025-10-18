import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';

/**
 * Get tag statistics and popular tags
 * GET /api/snippets/tags
 */
export async function GET() {
  try {
    // Get all snippets with tags
    const snippets = await prisma.snippets.findMany({
      select: {
        aiAnalysis: true
      },
      where: {
        aiAnalysis: {
          not: null
        }
      }
    });

    // Count tag frequencies
    const tagCounts: Record<string, number> = {};
    
    snippets.forEach(snippet => {
      const tags = (snippet.aiAnalysis as any)?.auto_tags || [];
      tags.forEach((tag: string) => {
        tagCounts[tag] = (tagCounts[tag] || 0) + 1;
      });
    });

    // Convert to array and sort by frequency
    const tagStats = Object.entries(tagCounts)
      .map(([tag, count]) => ({
        tag,
        count,
        percentage: ((count / snippets.length) * 100).toFixed(1)
      }))
      .sort((a, b) => b.count - a.count);

    return NextResponse.json({
      total_snippets: snippets.length,
      total_unique_tags: tagStats.length,
      average_tags_per_snippet: (
        Object.values(tagCounts).reduce((a, b) => a + b, 0) / snippets.length
      ).toFixed(1),
      tags: tagStats
    });

  } catch (error) {
    console.error('Tag stats error:', error);
    return NextResponse.json(
      { error: 'Failed to get tag statistics' },
      { status: 500 }
    );
  }
}
