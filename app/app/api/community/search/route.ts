

import { NextRequest, NextResponse } from 'next/server'

export async function GET(request: NextRequest) {
  try {
    const searchParams = request.nextUrl.searchParams
    const query = searchParams.get('q')
    
    if (!query) {
      return NextResponse.json({ error: 'Search query is required' }, { status: 400 })
    }
    
    // Mock search results based on query
    const mockResults = [
      {
        id: 'search-1',
        platform: 'github',
        title: `SQL ${query} Examples`,
        description: `Comprehensive examples and patterns for ${query} in SQL Server.`,
        author: 'community-contributor',
        url: 'https://github.com/sql-examples/repo',
        tags: [query.toLowerCase(), 'examples', 'tsql'],
        score: 95,
        createdAt: new Date('2024-01-10'),
        content: `-- Examples related to ${query}`
      },
      {
        id: 'search-2',
        platform: 'stackoverflow',
        title: `How to optimize ${query} in SQL Server?`,
        description: `Performance optimization techniques for ${query} operations.`,
        author: 'sql-optimizer',
        url: 'https://stackoverflow.com/questions/search',
        tags: [query.toLowerCase(), 'optimization', 'performance'],
        score: 78,
        createdAt: new Date('2024-01-09'),
        content: `Best practices for ${query}`
      }
    ]
    
    return NextResponse.json(mockResults)
  } catch (error) {
    console.error('Error searching community:', error)
    return NextResponse.json({ error: 'Search failed' }, { status: 500 })
  }
}

