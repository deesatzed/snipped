
// Storage configuration API endpoints

import { NextRequest, NextResponse } from 'next/server'

export const dynamic = 'force-dynamic'

export async function GET() {
  try {
    const dbUrl = process.env.DATABASE_URL || ''
    let host = ''
    let database = ''
    try {
      if (dbUrl) {
        const u = new URL(dbUrl.replace('postgresql://', 'http://')) // hack to parse
        host = u.hostname
        database = u.pathname.replace('/', '')
      }
    } catch {}
    const kind = host === 'postgres' ? 'docker' : (host === 'localhost' || host === '127.0.0.1') ? 'local' : (host ? 'remote' : 'unknown')
    return NextResponse.json({
      mode: 'cloud',
      currentMode: 'cloud',
      localAvailable: false, // SQLite local mode not enabled in this build
      cloudAvailable: !!process.env.DATABASE_URL,
      connectionInfo: { kind, host, database }
    })
  } catch (error: any) {
    console.error('Error loading storage config:', error)
    return NextResponse.json(
      { error: 'Failed to load storage configuration' },
      { status: 500 }
    )
  }
}

export async function POST(request: NextRequest) {
  try {
    const { mode } = await request.json()

    // For now, always use cloud storage
    if (mode !== 'cloud') {
      return NextResponse.json(
        { error: 'Only cloud storage is currently available.' },
        { status: 400 }
      )
    }

    // Verify database connection
    if (!process.env.DATABASE_URL) {
      return NextResponse.json(
        { error: 'Cloud storage not available. DATABASE_URL not configured.' },
        { status: 400 }
      )
    }

    return NextResponse.json({
      success: true,
      mode: 'cloud',
      message: 'Using PostgreSQL database storage'
    })
  } catch (error: any) {
    console.error('Error updating storage config:', error)
    return NextResponse.json(
      { error: 'Failed to update storage configuration' },
      { status: 500 }
    )
  }
}
