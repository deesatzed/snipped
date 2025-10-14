import { NextRequest, NextResponse } from 'next/server'
import { getStorageManager } from '@/lib/storage'
import { aiNormalizeSQL } from '@/lib/ai-normalizer'

export const dynamic = 'force-dynamic'
export const runtime = 'nodejs'

export async function POST(request: NextRequest) {
  try {
    const body = await request.json()
    const ids: string[] = body?.ids || []
    if (!ids.length) return NextResponse.json({ error: 'ids required' }, { status: 400 })
    const storage = await getStorageManager()
    const results: Record<string, any> = {}
    for (const id of ids) {
      const snip = await storage.getSnippet(id)
      if (!snip) continue
      const ai = await aiNormalizeSQL(snip.content)
      if (ai) results[id] = { title: snip.title, normalized: ai.normalized, notes: ai.notes }
    }
    return NextResponse.json({ results })
  } catch (e: any) {
    return NextResponse.json({ error: e?.message || 'failed' }, { status: 500 })
  }
}
