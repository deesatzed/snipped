import { z } from 'zod';

// Logger utility with structured logging
export interface LogContext {
  [key: string]: any;
}

export function logDebug(message: string, context?: LogContext) {
  console.log(JSON.stringify({
    level: 'debug',
    message,
    timestamp: new Date().toISOString(),
    ...context
  }));
}

export function logInfo(message: string, context?: LogContext) {
  console.log(JSON.stringify({
    level: 'info',
    message,
    timestamp: new Date().toISOString(),
    ...context
  }));
}

export function logWarn(message: string, context?: LogContext) {
  console.warn(JSON.stringify({
    level: 'warn',
    message,
    timestamp: new Date().toISOString(),
    ...context
  }));
}

export function logError(error: any, context?: LogContext) {
  const errorInfo = error instanceof Error
    ? { message: error.message, stack: error.stack }
    : { error: String(error) };

  console.error(JSON.stringify({
    level: 'error',
    message: error instanceof Error ? error.message : 'Unknown error',
    timestamp: new Date().toISOString(),
    ...errorInfo,
    ...context
  }));
}

// SQL parsing utilities
export interface SQLSnippet {
  title?: string;
  content: string;
}

// Split SQL file content into individual snippets
export function splitSQLFile(content: string, baseTitle: string): SQLSnippet[] {
  const snippets: SQLSnippet[] = [];
  const statements = content.split(/;\s*(?=GO|SELECT|INSERT|UPDATE|DELETE|CREATE|ALTER|DROP)/i);

  for (let i = 0; i < statements.length; i++) {
    const statement = statements[i].trim();
    if (statement && !statement.match(/^GO$/i)) {
      const title = statements.length > 1
        ? `${baseTitle} - Part ${i + 1}`
        : baseTitle;

      snippets.push({
        title,
        content: statement + (statement.endsWith(';') ? '' : ';')
      });
    }
  }

  // If no statements were found, treat the whole content as one snippet
  if (snippets.length === 0 && content.trim()) {
    snippets.push({
      title: baseTitle,
      content: content.trim()
    });
  }

  logDebug('SQL file split', { originalLength: content.length, snippetsCount: snippets.length });
  return snippets;
}

// Validate SQL content (basic safety checks)
export function validateSQLContent(content: string): { valid: boolean; errors: string[] } {
  const errors: string[] = [];

  // Check for potentially dangerous operations
  const dangerousPatterns = [
    /DROP\s+DATABASE/i,
    /TRUNCATE\s+TABLE/i,
    /EXEC\s*\(/i,
    /xp_cmdshell/i,
    /sp_executesql/i,
    /--\s*dump/i,
    /--\s*backup/i
  ];

  for (const pattern of dangerousPatterns) {
    if (pattern.test(content)) {
      errors.push(`Potentially dangerous SQL pattern detected: ${pattern.source}`);
    }
  }

  // Check for basic SQL structure
  if (!content.includes('SELECT') && !content.includes('INSERT') &&
      !content.includes('UPDATE') && !content.includes('DELETE') &&
      !content.includes('CREATE') && !content.includes('ALTER')) {
    errors.push('No recognized SQL keywords found');
  }

  return {
    valid: errors.length === 0,
    errors
  };
}

// Sanitize filename for filesystem safety
export function sanitizeFilename(filename: string): string {
  return filename
    .replace(/[^a-zA-Z0-9._-]/g, '_')
    .replace(/_{2,}/g, '_')
    .replace(/^_+|_+$/g, '')
    .substring(0, 100); // Limit length
}

// Input validation schemas
export const createSnippetSchema = z.object({
  title: z.string().min(1).max(200),
  content: z.string().min(1).max(100000), // 100KB limit
  fileName: z.string().optional(),
  fileSize: z.number().optional(),
  sqlDialect: z.string().optional(),
});

export const searchSnippetsSchema = z.object({
  searchTerm: z.string().optional(),
  category: z.string().optional(),
  complexity: z.enum(['low', 'medium', 'high']).optional(),
  sortBy: z.enum(['createdAt', 'title', 'viewCount']).optional(),
  sortOrder: z.enum(['asc', 'desc']).optional(),
});
