
import { NextRequest, NextResponse } from 'next/server'
import { getStorageManager } from '@/lib/storage'
import { splitSQLFile } from '@/lib/sql-splitter'
import { logDebug, logError, logWarn } from '@/lib/logger'
import { fileUploadSchema } from '@/lib/validation'
import { validateSQLContent } from '@/lib/utils'
import { validateFileContentAsync, validateFileType, sanitizeFilename } from '@/lib/security/file-security'
import { uploadRateLimit } from '@/lib/rate-limit'

export const dynamic = 'force-dynamic'

async function handleUpload(request: NextRequest) {
  try {
    // Get and validate form data
    const formData = await request.formData()
    const file = formData.get('file') as File

    if (!file) {
      return NextResponse.json(
        { error: 'No file provided', code: 'MISSING_FILE' },
        { status: 400 }
      )
    }

    // Validate file using Zod schema
    const validationResult = await fileUploadSchema.safeParseAsync({ file })
    if (!validationResult.success) {
      const errorMessage = validationResult.error.issues[0]?.message || 'File validation failed'
      logError(new Error(errorMessage), {
        msg: 'File validation failed',
        fileName: file.name,
        fileSize: file.size,
        errors: validationResult.error.issues
      })
      return NextResponse.json(
        { error: errorMessage, code: 'INVALID_FILE' },
        { status: 400 }
      )
    }

    // Validate file type and content security
    const fileTypeValidation = validateFileType(file)
    if (!fileTypeValidation.valid) {
      logError(new Error(fileTypeValidation.reason!), {
        msg: 'File type validation failed',
        fileName: file.name,
        fileType: file.type
      })
      return NextResponse.json(
        { error: fileTypeValidation.reason, code: 'INVALID_FILE_TYPE' },
        { status: 400 }
      )
    }

    // Perform deep content security analysis
    const securityResult = await validateFileContentAsync(file)
    if (!securityResult.isSafe) {
      const errorMessage = `File security check failed: ${securityResult.threats.join(', ')}`
      logError(new Error(errorMessage), {
        msg: 'File security validation failed',
        fileName: file.name,
        fileSize: file.size,
        threats: securityResult.threats,
        warnings: securityResult.warnings
      })
      return NextResponse.json(
        {
          error: errorMessage,
          details: securityResult.threats,
          code: 'INSECURE_FILE'
        },
        { status: 400 }
      )
    }

    // Log warnings if any
    if (securityResult.warnings.length > 0) {
      logWarn('File uploaded with security warnings', {
        fileName: file.name,
        warnings: securityResult.warnings
      })
    }

    // Additional content validation
    const content = await file.text()

    // Validate SQL content for security
    const contentValidation = validateSQLContent(content)
    if (!contentValidation.valid) {
      logError(new Error('Content validation failed'), {
        msg: 'SQL content validation failed',
        fileName: file.name,
        errors: contentValidation.errors
      })
      return NextResponse.json(
        {
          error: 'File contains potentially dangerous content',
          details: contentValidation.errors,
          code: 'DANGEROUS_CONTENT'
        },
        { status: 400 }
      )
    }

    // Sanitize title
    const baseTitle = file.name
      .replace(/\.(sql|txt)$/i, '')
      .replace(/[^a-zA-Z0-9\s\-_]/g, '') // Remove special characters
      .replace(/\s+/g, ' ') // Normalize whitespace
      .trim()
      .substring(0, 100) // Limit length

    const storage = await getStorageManager()

    // Save file using storage manager (for reference/downloads)
    logDebug('Upload: saving file', {
      name: file.name,
      size: file.size,
      sanitizedTitle: baseTitle
    })
    await storage.saveFile(file)

    // Split into individual SQL snippets
    const parts = splitSQLFile(content, baseTitle)
    logDebug('Upload: split parts', { parts: parts.length })

    // Create a snippet per part with error handling
    const createdIds: string[] = []
    const errors: string[] = []

    for (const [idx, part] of parts.entries()) {
      try {
        const created = await storage.createSnippet({
          title: part.title || `${baseTitle} #${idx + 1}`,
          content: part.content,
          fileName: file.name,
          fileSize: new Blob([part.content]).size,
          sqlDialect: 'SQL Server 2014',
          analysisStatus: 'pending',
          uploadedAt: new Date(),
          lastViewed: new Date(),
          viewCount: 0,
        })
        createdIds.push(created.id)
      } catch (error: any) {
        const errorMsg = `Failed to create snippet ${idx + 1}: ${error.message}`
        errors.push(errorMsg)
        logError(error, {
          msg: 'Snippet creation failed',
          snippetIndex: idx,
          title: part.title
        })
      }
    }

    // Return response with results
    const response = {
      success: createdIds.length > 0,
      snippetIds: createdIds,
      createdCount: createdIds.length,
      totalParts: parts.length,
      errors: errors.length > 0 ? errors : undefined,
      message: createdIds.length > 0
        ? `Successfully processed ${createdIds.length} of ${parts.length} snippets`
        : 'No snippets could be created from the file'
    }

    logDebug('Upload completed', {
      success: response.success,
      createdCount: createdIds.length,
      totalParts: parts.length,
      errorCount: errors.length
    })

    return NextResponse.json(response, {
      status: response.success ? 200 : 207 // 207 = Multi-Status for partial success
    })

  } catch (error: any) {
    logError(error, {
      msg: 'Upload error',
      userAgent: request.headers.get('user-agent'),
      ip: request.headers.get('x-forwarded-for') || 'unknown'
    })

    // Don't expose internal error details
    return NextResponse.json(
      {
        error: 'Upload failed due to an internal error',
        code: 'INTERNAL_ERROR'
      },
      { status: 500 }
    )
  }
}

export const POST = uploadRateLimit(handleUpload);
