import { NextResponse } from 'next/server'
import { PrismaClient } from '@prisma/client'

export const dynamic = 'force-dynamic'
export const runtime = 'nodejs'

export async function POST() {
  const prisma = new PrismaClient()
  try {
    await prisma.$executeRawUnsafe(`CREATE EXTENSION IF NOT EXISTS pg_trgm;`)
    await prisma.$executeRawUnsafe(`CREATE INDEX IF NOT EXISTS idx_snippets_canonical_trgm ON "snippets" USING GIN ("canonicalContent" gin_trgm_ops);`)
    return NextResponse.json({ success: true })
  } catch (e: any) {
    return NextResponse.json({ error: e?.message || 'failed' }, { status: 500 })
  } finally {
    await prisma.$disconnect()
  }
}
