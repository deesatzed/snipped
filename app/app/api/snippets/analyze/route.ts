

import { NextRequest, NextResponse } from 'next/server'
import { SQLAnalyzer } from '@/lib/sql-analyzer'

export async function POST(request: NextRequest) {
  try {
    const { snippetId, sqlContent } = await request.json()
    
    if (!sqlContent && !snippetId) {
      return NextResponse.json({ error: 'SQL content or snippet ID is required' }, { status: 400 })
    }
    
    let content = sqlContent
    
    // If snippetId provided, fetch the content from database
    if (snippetId && !content) {
      // In real implementation, fetch from database
      // const snippet = await prisma.snippet.findUnique({ where: { id: snippetId } })
      // content = snippet?.content
      content = "-- Sample SQL for analysis\nSELECT * FROM Users WHERE Status = 'Active'"
    }
    
    if (!content) {
      return NextResponse.json({ error: 'No SQL content to analyze' }, { status: 400 })
    }
    
    const analyzer = new SQLAnalyzer()
    const analysis = await analyzer.analyzeSQL(content)
    
    return NextResponse.json(analysis)
  } catch (error) {
    console.error('Error analyzing SQL:', error)
    return NextResponse.json({ error: 'Analysis failed' }, { status: 500 })
  }
}

