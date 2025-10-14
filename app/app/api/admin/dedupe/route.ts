import { NextRequest, NextResponse } from 'next/server'
import fs from 'fs/promises'
import path from 'path'

export const dynamic = 'force-dynamic'
export const runtime = 'nodejs'

export async function POST(request: NextRequest) {
  try {
    const form = await request.formData()
    const json = form.get('json') as string
    if (!json) return NextResponse.json({ error: 'json required' }, { status: 400 })
    // Validate JSON
    JSON.parse(json)
    const p = path.join(process.cwd(), 'app', 'dedupe.config.json')
    await fs.writeFile(p, json, 'utf8')
    return NextResponse.redirect(new URL('/admin/dedupe', request.url))
  } catch (e: any) {
    return NextResponse.json({ error: e?.message || 'failed' }, { status: 400 })
  }
}
