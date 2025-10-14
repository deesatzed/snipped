import { NextRequest, NextResponse } from 'next/server'
import { PrismaClient } from '@prisma/client'

export const dynamic = 'force-dynamic'

const prisma = new PrismaClient()

export async function POST(request: NextRequest) {
  try {
    const body = await request.json().catch(() => ({}))
    const status = (body.status as string) || 'pending'
    const limit = Math.min(Math.max(parseInt(body.limit, 10) || 50, 1), 500)

    const snippets = await prisma.snippet.findMany({
      where: { analysisStatus: status },
      select: { id: true },
      take: limit,
      orderBy: { uploadedAt: 'asc' },
    })

    return NextResponse.json({
      status,
      count: snippets.length,
      ids: snippets.map(s => s.id),
    })
  } catch (error: any) {
    return NextResponse.json({ error: error?.message || 'Failed to list snippets' }, { status: 500 })
  }
}

