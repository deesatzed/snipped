import { NextRequest, NextResponse } from 'next/server'
import { getStorageManager } from '@/lib/storage'

export const dynamic = 'force-dynamic'
export const runtime = 'nodejs'

export async function GET(_req: NextRequest, { params }: { params: Promise<{ id: string }> }) {
  try {
    const { id } = await params
    const storage = await getStorageManager()
    const snip = await storage.getSnippet(id)
    if (!snip) return NextResponse.json({ error: 'Not found' }, { status: 404 })

    const hasEnvKey = !!process.env.OPENAI_API_KEY
    const effectiveModel = process.env.LLM_MODEL || 'gpt-5'

    return NextResponse.json({
      id: snip.id,
      status: snip.analysisStatus,
      result: snip.aiAnalysis || null,
      hasEnvKey,
      effectiveModel,
    })
  } catch (e: any) {
    return NextResponse.json({ error: e?.message || 'Failed' }, { status: 500 })
  }
}

