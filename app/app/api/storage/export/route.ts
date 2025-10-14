
// Data export API endpoint

import { NextRequest, NextResponse } from 'next/server'
import { getStorageManager } from '@/lib/storage'

export const dynamic = 'force-dynamic'

export async function POST(request: NextRequest) {
  try {
    const { format, includeFiles } = await request.json()

    const storage = await getStorageManager()
    const exportData = await storage.exportData()

    if (format === 'json') {
      return NextResponse.json({
        success: true,
        data: exportData,
        filename: `snipperdoodle-export-${new Date().toISOString().split('T')[0]}.json`
      })
    }

    return NextResponse.json(
      { error: 'Unsupported export format' },
      { status: 400 }
    )
  } catch (error: any) {
    console.error('Error exporting data:', error)
    return NextResponse.json(
      { error: error?.message || 'Failed to export data' },
      { status: 500 }
    )
  }
}
