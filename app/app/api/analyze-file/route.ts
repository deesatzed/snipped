import { NextRequest } from 'next/server'
import { analyzeAndCreateSnippetsFromContent } from '@/lib/ai-file-analyzer'

export const dynamic = 'force-dynamic'
export const runtime = 'nodejs'

export async function POST(request: NextRequest) {
  try {
    const { content, fileName } = await request.json()
    if (!content || !fileName) {
      return new Response(JSON.stringify({ error: 'content and fileName are required' }), { status: 400 })
    }

    const result = await analyzeAndCreateSnippetsFromContent(content, fileName)
    console.log('analyze-file result:', result)
    
    // Count actual snippets from AI response
    let snippetsCreated = 0
    if (result.ok && result.analysisSessionId) {
      // Get the analysis session to check the AI results
      const { PrismaClient } = await import('@prisma/client')
      const prisma = new PrismaClient()
      try {
        const session = await prisma.analysisSession.findUnique({
          where: { id: result.analysisSessionId }
        })
        if (session?.results && typeof session.results === 'object') {
          const aiResults = session.results as any
          snippetsCreated = aiResults.snippets?.length || 0
          console.log('AI Results found:', { snippetsCount: snippetsCreated, hasResults: !!session.results })
        } else {
          console.log('No AI results found in session:', { sessionId: result.analysisSessionId, hasSession: !!session })
        }
      } catch (dbError) {
        console.log('Database error getting snippets count:', dbError)
      } finally {
        await prisma.$disconnect()
      }
    }
    
    return new Response(JSON.stringify({ success: true, snippetsCreated, ...result }), { status: 200, headers: { 'Content-Type': 'application/json' } })
  } catch (error: any) {
    console.log('analyze-file error:', error)
    return new Response(JSON.stringify({ error: error?.message || 'Failed to analyze file' }), { status: 500 })
  }
}
