import { NextRequest, NextResponse } from 'next/server'
import { getStorageManager } from '@/lib/storage'
import { previewNormalize } from '@/lib/normalizer'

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
      const prev = await previewNormalize(snip.content)
      results[id] = { title: snip.title, preview: prev }
    }
    return NextResponse.json({ results })
  } catch (e: any) {
    return NextResponse.json({ error: e?.message || 'failed' }, { status: 500 })
  }
}
