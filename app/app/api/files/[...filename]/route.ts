
import { NextRequest, NextResponse } from 'next/server'
import path from 'path'
import fs from 'fs/promises'
import { lookup } from 'mime-types'

export const dynamic = 'force-dynamic'

export async function GET(
  request: NextRequest,
  { params }: { params: Promise<{ filename: string[] }> }
) {
  try {
    const resolvedParams = await params
    if (!resolvedParams.filename || resolvedParams.filename.length === 0) {
      return new NextResponse('File not found', { status: 404 })
    }

    // Join the filename parts to handle nested paths
    const filename = resolvedParams.filename.join('/')
    
    // Sanitize filename to prevent directory traversal
    const sanitizedFilename = path.normalize(filename).replace(/^(\.\.[\/\\])+/, '')
    
    // Construct file path - files are saved in uploads folder at project root
    const filepath = path.join(process.cwd(), 'uploads', sanitizedFilename)
    
    // Check if file exists and read it
    const fileBuffer = await fs.readFile(filepath)
    
    // Get content type based on file extension
    const contentType = lookup(sanitizedFilename) || 'application/octet-stream'
    
    // Return file with proper headers
    return new NextResponse(fileBuffer, {
      headers: {
        'Content-Type': contentType,
        'Content-Disposition': `inline; filename="${path.basename(sanitizedFilename)}"`,
        'Cache-Control': 'public, max-age=31536000, immutable',
      },
    })
  } catch (error: any) {
    console.error('File serving error:', error)
    return new NextResponse('File not found', { status: 404 })
  }
}
