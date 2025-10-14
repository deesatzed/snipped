import { NextRequest, NextResponse } from 'next/server'
import { getStorageManager } from '@/lib/storage'
import crypto from 'crypto'

export const dynamic = 'force-dynamic'
export const runtime = 'nodejs'

function canonicalize(sql: string): string {
  let s = sql.replace(/\/\*[\s\S]*?\*\//g, '')
  s = s.replace(/--.*$/gm, '')
  s = s.replace(/\s+/g, ' ').trim()
  return s
}
function hash(str: string): string { return crypto.createHash('sha256').update(str).digest('hex') }

export async function POST(request: NextRequest) {
  try {
    const body = await request.json()
    const ops: Record<string, { normalized: string; parameterSpec?: any }> = body?.operationsById || {}
    const storage = await getStorageManager()
    const updated: string[] = []
    for (const [id, val] of Object.entries(ops)) {
      const snip = await storage.getSnippet(id)
      if (!snip) continue
      const normalized = val.normalized
      const canonical = canonicalize(normalized)
      const contentHash = hash(canonical)
      
      await storage.updateSnippet(id, {
        content: normalized,
        canonicalContent: canonical,
        contentHash: contentHash,
        parameterSpec: val.parameterSpec,
        normalized: true,
      } as any) // Cast to any since these fields may not be in SnippetUpdateData type
      updated.push(id)
    }
    return NextResponse.json({ success: true, updated })
  } catch (e: any) {
    return NextResponse.json({ error: e?.message || 'failed' }, { status: 500 })
  }
}
