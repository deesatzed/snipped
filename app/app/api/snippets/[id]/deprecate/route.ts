import { NextRequest, NextResponse } from 'next/server'
import { PrismaClient } from '@prisma/client'

export const dynamic = 'force-dynamic'

const prisma = new PrismaClient()

export async function POST(request: NextRequest, { params }: { params: Promise<{ id: string }> }) {
  try {
    const { id } = await params
    const { reason, replacementId } = await request.json()
    if (!id) return NextResponse.json({ error: 'id required' }, { status: 400 })

    // Note: deprecatedReason and version fields don't exist in schema
    // Storing deprecation info in purpose field for now
    const data: any = { 
      purpose: `DEPRECATED: ${reason || 'duplicate'}${replacementId ? ` (replaced by ${replacementId})` : ''}`
    }

    await prisma.snippet.update({ where: { id }, data })
    return NextResponse.json({ success: true })
  } catch (error: any) {
    return NextResponse.json({ error: error?.message || 'Failed to deprecate' }, { status: 500 })
  }
}

