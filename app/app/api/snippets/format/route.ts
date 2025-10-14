

import { NextRequest, NextResponse } from 'next/server'
import { SQLAnalyzer } from '@/lib/sql-analyzer'

export async function POST(request: NextRequest) {
  try {
    const { sqlContent, dialect = 'tsql' } = await request.json()
    
    if (!sqlContent) {
      return NextResponse.json({ error: 'SQL content is required' }, { status: 400 })
    }
    
    const analyzer = new SQLAnalyzer()
    const formattedSQL = analyzer.formatSQL(sqlContent, dialect)
    
    return NextResponse.json({ formatted: formattedSQL })
  } catch (error) {
    console.error('Error formatting SQL:', error)
    return NextResponse.json({ error: 'Formatting failed' }, { status: 500 })
  }
}

