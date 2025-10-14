
import { NextResponse } from 'next/server'
import { getStorageManager } from '@/lib/storage'

export const dynamic = 'force-dynamic'

export async function GET() {
  try {
    const storage = await getStorageManager()
    const tags = await storage.getTags()

    return NextResponse.json(tags)
  } catch (error: any) {
    console.error('Error fetching tags:', error)
    return NextResponse.json(
      { error: error?.message || 'Failed to fetch tags' },
      { status: 500 }
    )
  }
}
