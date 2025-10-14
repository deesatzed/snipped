import { NextRequest, NextResponse } from 'next/server'
import { getStorageManager } from '@/lib/storage'

export const dynamic = 'force-dynamic'
export const runtime = 'nodejs'

export async function DELETE(_request: NextRequest, { params }: { params: Promise<{ id: string }> }) {
  try {
    const { id } = await params
    const storage = await getStorageManager()
    await storage.deleteSnippet(id)
    return NextResponse.json({ success: true })
  } catch (e: any) {
    return NextResponse.json({ error: e?.message || 'Failed to delete snippet' }, { status: 500 })
  }
}

