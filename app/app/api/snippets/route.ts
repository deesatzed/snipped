
import { NextRequest, NextResponse } from 'next/server'
import { getStorageManager } from '@/lib/storage'

export const dynamic = 'force-dynamic'

export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url)
    const searchTerm = searchParams.get('searchTerm') || searchParams.get('search') || ''
    const category = searchParams.get('category') || ''
    const complexity = searchParams.get('complexity') || ''
    const sortBy = searchParams.get('sortBy') || 'createdAt'
    const sortOrder = searchParams.get('sortOrder') || 'desc'
    
    // Pagination support
    const page = parseInt(searchParams.get('page') || '1', 10)
    const limit = parseInt(searchParams.get('limit') || '50', 10)
    const skip = (page - 1) * limit
    const take = Math.min(limit, 100) // Cap at 100

    const storage = await getStorageManager()
    
    const snippets = await storage.searchSnippets({
      searchTerm: searchTerm || undefined,
      category: category || undefined,
      complexity: complexity || undefined,
      sortBy,
      sortOrder: sortOrder as 'asc' | 'desc',
      skip,
      take
    })

    return NextResponse.json(snippets)
  } catch (error: any) {
    console.error('Error fetching snippets:', error)
    return NextResponse.json(
      { error: error?.message || 'Failed to fetch snippets' },
      { status: 500 }
    )
  }
}

export async function POST(request: NextRequest) {
  try {
    const data = await request.json()
    
    if (!data.title || !data.content) {
      return NextResponse.json(
        { error: 'Title and content are required' },
        { status: 400 }
      )
    }

    const storage = await getStorageManager()
    
    // Create snippet from pasted text
    const snippet = await storage.createSnippet({
      title: data.title,
      content: data.content,
      fileName: data.fileName || `${data.title.replace(/[^a-zA-Z0-9]/g, '_')}.sql`,
      fileSize: data.fileSize || new Blob([data.content]).size,
      sqlDialect: data.sqlDialect || 'SQL Server 2014',
      analysisStatus: 'pending',
      uploadedAt: new Date(),
      lastViewed: new Date(),
      viewCount: 0
    })

    return NextResponse.json({
      success: true,
      id: snippet.id,
      message: 'Snippet created successfully'
    })

  } catch (error: any) {
    console.error('Error creating snippet:', error)
    return NextResponse.json(
      { error: error?.message || 'Failed to create snippet' },
      { status: 500 }
    )
  }
}
