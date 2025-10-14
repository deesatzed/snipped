
// Data import API endpoint

import { NextRequest, NextResponse } from 'next/server'
import { getStorageManager } from '@/lib/storage'
import type { ExportData } from '@/lib/storage'

export const dynamic = 'force-dynamic'

export async function POST(request: NextRequest) {
  try {
    const formData = await request.formData()
    const file = formData.get('file') as File

    if (!file) {
      return NextResponse.json(
        { error: 'No import file provided' },
        { status: 400 }
      )
    }

    // Validate file type
    if (!file.name.endsWith('.json')) {
      return NextResponse.json(
        { error: 'Invalid file type. Only JSON files are supported.' },
        { status: 400 }
      )
    }

    // Parse import data
    const content = await file.text()
    let importData: ExportData

    try {
      importData = JSON.parse(content)
    } catch (parseError) {
      return NextResponse.json(
        { error: 'Invalid JSON format in import file.' },
        { status: 400 }
      )
    }

    // Validate import data structure
    if (!importData.snippets || !Array.isArray(importData.snippets)) {
      return NextResponse.json(
        { error: 'Invalid import data structure. Missing or invalid snippets array.' },
        { status: 400 }
      )
    }

    // Import data
    const storage = await getStorageManager()
    await storage.importData(importData)

    return NextResponse.json({
      success: true,
      message: `Successfully imported ${importData.snippets.length} snippets, ${importData.categories?.length || 0} categories, and ${importData.tags?.length || 0} tags.`
    })

  } catch (error: any) {
    console.error('Error importing data:', error)
    return NextResponse.json(
      { error: error?.message || 'Failed to import data' },
      { status: 500 }
    )
  }
}
