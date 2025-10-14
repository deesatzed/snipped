import { NextRequest, NextResponse } from 'next/server'
import { PrismaClient } from '@prisma/client'

export const dynamic = 'force-dynamic'
export const runtime = 'nodejs'

export async function GET(_req: NextRequest, { params }: { params: Promise<{ id: string }> }) {
  const prisma = new PrismaClient()
  const { id } = await params

  if (!id) {
    return NextResponse.json({ error: 'ID is required' }, { status: 400 })
  }

  try {
    const session = await prisma.analysisSession.findUnique({
      where: { id },
    })

    if (!session) {
      return NextResponse.json({ error: 'Analysis session not found' }, { status: 404 })
    }

    return NextResponse.json(session, { status: 200 })
  } catch (error: any) {
    return NextResponse.json({ error: error?.message || 'Failed to fetch session' }, { status: 500 })
  }
}
