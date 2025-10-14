import { NextResponse } from 'next/server'
import { PrismaClient } from '@prisma/client'

export const dynamic = 'force-dynamic'
export const runtime = 'nodejs'

export async function GET() {
  const prisma = new PrismaClient()
  try {
    const ext = await prisma.$queryRawUnsafe<{ exists: boolean }[]>(`SELECT EXISTS (SELECT 1 FROM pg_extension WHERE extname='pg_trgm') as exists;`)
    const idx = await prisma.$queryRawUnsafe<{ exists: boolean }[]>(`SELECT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname='idx_snippets_canonical_trgm') as exists;`)
    return NextResponse.json({ hasPgTrgm: !!ext?.[0]?.exists, hasIndex: !!idx?.[0]?.exists })
  } catch (e: any) {
    return NextResponse.json({ hasPgTrgm: false, hasIndex: false })
  } finally {
    await prisma.$disconnect()
  }
}
