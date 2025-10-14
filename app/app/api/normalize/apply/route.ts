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
      // Note: rawContent, canonicalContent, contentHash, parameterSpec, normalized fields don't exist in schema
      // Just update the content for now
      const normalized = val.normalized
      await storage.updateSnippet(id, {
        content: normalized,
        purpose: snip.purpose ? `${snip.purpose} (normalized)` : 'Normalized SQL'
      })
      updated.push(id)
    }
    return NextResponse.json({ success: true, updated })
  } catch (e: any) {
    return NextResponse.json({ error: e?.message || 'failed' }, { status: 500 })
  }
}
