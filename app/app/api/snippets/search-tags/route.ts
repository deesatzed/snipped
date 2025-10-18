import { NextRequest, NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';

/**
 * Enhanced search endpoint that includes AI-generated tags
 * GET /api/snippets/search-tags?q=window-function&limit=10
 */
export async function GET(request: NextRequest) {
  try {
    const searchParams = request.nextUrl.searchParams;
    const query = searchParams.get('q') || '';
    const limit = Math.min(parseInt(searchParams.get('limit') || '20'), 100);
    
    if (!query) {
      return NextResponse.json({ error: 'Query parameter required' }, { status: 400 });
    }

    // Use raw SQL to search in JSONB tags
    const snippets = await prisma.$queryRaw`
      SELECT 
        id,
        title,
        content,
        "fileName",
        "analysisStatus",
        complexity,
        purpose,
        "aiAnalysis",
        "uploadedAt"
      FROM snippets
      WHERE 
        -- Search in title
        LOWER(title) LIKE LOWER(${'%' + query + '%'})
        OR
        -- Search in content
        LOWER(content) LIKE LOWER(${'%' + query + '%'})
        OR
        -- Search in purpose
        LOWER(purpose) LIKE LOWER(${'%' + query + '%'})
        OR
        -- Search in AI tags (JSONB)
        EXISTS (
          SELECT 1 
          FROM jsonb_array_elements_text("aiAnalysis"->'auto_tags') AS tag
          WHERE LOWER(tag) LIKE LOWER(${'%' + query + '%'})
        )
      ORDER BY "uploadedAt" DESC
      LIMIT ${limit}
    `;

    return NextResponse.json({
      query,
      total: snippets.length,
      snippets
    });

  } catch (error) {
    console.error('Search error:', error);
    return NextResponse.json(
      { error: 'Search failed', details: error instanceof Error ? error.message : 'Unknown error' },
      { status: 500 }
    );
  }
}
