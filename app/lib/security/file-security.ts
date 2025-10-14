import { logWarn, logError } from '../logger';

export interface FileSecurityResult {
  isSafe: boolean;
  threats: string[];
  warnings: string[];
}

// File signature database for common file types
const FILE_SIGNATURES: Record<string, Buffer[]> = {
  // Executable files
  'exe': [Buffer.from('4D5A', 'hex')], // MZ header
  'dll': [Buffer.from('4D5A', 'hex')], // MZ header
  'elf': [Buffer.from('7F454C46', 'hex')], // ELF header

  // Archive files
  'zip': [Buffer.from('504B0304', 'hex')], // PK header
  'rar': [Buffer.from('52617221', 'hex')], // Rar! header
  '7z': [Buffer.from('377ABCAF271C', 'hex')], // 7z header

  // Document files that could contain macros
  'doc': [Buffer.from('D0CF11E0A1B11AE1', 'hex')], // OLE2 header (old Office)
  'xls': [Buffer.from('D0CF11E0A1B11AE1', 'hex')], // OLE2 header
  'docx': [Buffer.from('504B0304', 'hex')], // ZIP header (new Office)
  'xlsx': [Buffer.from('504B0304', 'hex')], // ZIP header
};

// Content type validation (async version for File objects)
export async function validateFileContentAsync(file: File): Promise<FileSecurityResult> {
  const result: FileSecurityResult = {
    isSafe: true,
    threats: [],
    warnings: []
  };

  try {
    // Read first 64 bytes for signature checking
    const header = await file.slice(0, 64).arrayBuffer();
    const headerBuffer = Buffer.from(header);

    // Check for dangerous file signatures
    for (const [type, signatures] of Object.entries(FILE_SIGNATURES)) {
      for (const signature of signatures) {
        if (headerBuffer.subarray(0, signature.length).equals(signature)) {
          result.isSafe = false;
          result.threats.push(`File contains ${type.toUpperCase()} signature - potential executable or archive file`);
          break;
        }
      }
      if (!result.isSafe) break;
    }

    // Additional content analysis
    if (file.type === 'text/plain') {
      // For text files, check for potentially dangerous content
      const content = await file.text();

      // Check for script tags or JavaScript code
      if (/<script|javascript:|vbscript:|onload=|onerror=/i.test(content)) {
        result.isSafe = false;
        result.threats.push('File contains script code or event handlers');
      }

      // Check for SQL injection patterns
      if (/(\b(union|select|insert|update|delete|drop|create|alter)\b.*\bexec\b)/i.test(content)) {
        result.warnings.push('File contains potentially dangerous SQL patterns');
      }

      // Check for very long lines (could indicate obfuscated code)
      const lines = content.split('\n');
      const longLines = lines.filter(line => line.length > 1000);
      if (longLines.length > 0) {
        result.warnings.push('File contains unusually long lines that may indicate obfuscated content');
      }
    }

    // Size validation (additional check beyond the basic 5MB limit)
    if (file.size > 10 * 1024 * 1024) { // 10MB
      result.isSafe = false;
      result.threats.push('File size exceeds security limits');
    }

    // Check filename for suspicious patterns
    const suspiciousPatterns = [
      /\.\./, // Directory traversal
      /[<>:|?*]/, // Invalid filename characters
      /\s{2,}/, // Multiple spaces
      /^[.-]/, // Starts with dot or dash
      /[.-]$/, // Ends with dot or dash
    ];

    for (const pattern of suspiciousPatterns) {
      if (pattern.test(file.name)) {
        result.warnings.push('Filename contains suspicious patterns');
        break;
      }
    }

  } catch (error) {
    logError(error, { msg: 'File content validation failed', fileName: file.name });
    result.isSafe = false;
    result.threats.push('Unable to validate file content');
  }

  // Log results
  if (!result.isSafe) {
    logWarn('File security check failed', {
      fileName: file.name,
      fileSize: file.size,
      threats: result.threats,
      warnings: result.warnings
    });
  } else if (result.warnings.length > 0) {
    logWarn('File security check passed with warnings', {
      fileName: file.name,
      warnings: result.warnings
    });
  }

  return result;
}

// Sanitize filename for safe storage
export function sanitizeFilename(filename: string): string {
  if (!filename) return 'unnamed';
  
  // First, extract the last component from any path
  let basename = filename.split(/[\/\\]/).filter(Boolean).pop() || filename;
  // Remove .. patterns
  basename = basename.replace(/\.\./g, '');
  
  // Extract extension
  const lastDotIndex = basename.lastIndexOf('.');
  const extension = lastDotIndex > 0 ? basename.substring(lastDotIndex) : '';
  const nameWithoutExt = lastDotIndex > 0 ? basename.substring(0, lastDotIndex) : basename;
  
  let sanitized = nameWithoutExt
    // Remove or replace dangerous characters (but preserve dots within name)
    .replace(/[<>:"|?*\x00-\x1f]/g, '') // Remove invalid chars
    .replace(/^\.+/, '') // Remove leading dots
    .replace(/\s+/g, '_') // Replace spaces with underscores
    .replace(/_+/g, '_') // Remove multiple underscores
    .replace(/^_+|_+$/g, ''); // Trim underscores
  
  // If result is empty, return 'unnamed'
  if (!sanitized) {
    return 'unnamed';
  }
  
  // Combine with extension and limit length
  let result = sanitized + extension;
  if (result.length > 255) {
    // Trim name but keep extension
    const maxNameLength = 255 - extension.length;
    result = sanitized.substring(0, maxNameLength) + extension;
  }
  
  return result;
}

// Validate file type against content
export function validateFileType(file: File): { valid: boolean; reason?: string } {
  const allowedTypes = ['text/plain', 'application/sql'];
  const allowedExtensions = ['.sql', '.txt'];

  // Check MIME type
  if (!allowedTypes.includes(file.type) && file.type !== '') {
    return { valid: false, reason: `MIME type ${file.type} not allowed` };
  }

  // Check file extension
  const extension = file.name.toLowerCase().slice(file.name.lastIndexOf('.'));
  if (!allowedExtensions.includes(extension)) {
    return { valid: false, reason: `File extension ${extension} not allowed` };
  }

  return { valid: true };
}

// Backward compatibility exports
export const sanitizeFileName = sanitizeFilename;

export function isAllowedFileType(filename: string): boolean {
  const extension = filename.toLowerCase().slice(filename.lastIndexOf('.'));
  return ['.sql', '.txt'].includes(extension);
}

export const MAX_FILE_SIZE = 5 * 1024 * 1024; // 5MB
export const ALLOWED_EXTENSIONS = ['.sql', '.txt'];

export function validateFileUpload(file: File): void {
  // Check file size
  if (file.size > MAX_FILE_SIZE) {
    throw new Error(`File too large. Maximum size is ${MAX_FILE_SIZE / 1024 / 1024}MB.`);
  }

  // Sanitize filename first to check the actual filename after cleaning
  const sanitized = sanitizeFilename(file.name);
  
  // Check if sanitized filename has a valid extension
  const hasValidExtension = isAllowedFileType(sanitized);
  
  // Check if MIME type is allowed
  const allowedMimeTypes = ['text/plain', 'application/sql'];
  const hasValidMimeType = file.type && allowedMimeTypes.includes(file.type);
  
  // Accept if both MIME type is valid AND extension is valid (after sanitization)
  // OR if original filename has path but valid extension after sanitization
  if (hasValidMimeType && (hasValidExtension || file.name.includes('/'))) {
    return;
  }
  
  // Reject if no valid extension
  if (!hasValidExtension) {
    throw new Error('File type not allowed. Only .sql and .txt files are allowed.');
  }
}

// Synchronous content validation for testing
export function validateFileContent(content: string, filename: string): void {
  // Ensure content is a string
  if (typeof content !== 'string') {
    throw new Error('Content must be a string');
  }
  
  // Check for null bytes
  if (content.includes('\0')) {
    throw new Error('File contains null bytes');
  }

  // Check for script tags or JavaScript code
  if (/<script|javascript:|vbscript:|onload=|onerror=/i.test(content)) {
    throw new Error('File contains potentially malicious script code');
  }

  // Check for SQL injection patterns (very basic check)
  if (/;\s*DROP\s+TABLE/i.test(content)) {
    throw new Error('File contains potentially malicious SQL patterns');
  }

  // Check for command injection patterns
  if (/\$\(|\$\{|`|&&|\|\||;.*rm\s|;.*wget\s|;.*curl\s/i.test(content)) {
    throw new Error('File contains potentially malicious command injection patterns');
  }

  // Check for very long lines (could indicate obfuscated code)
  const lines = content.split('\n');
  const longLines = lines.filter(line => line.length > 10000);
  if (longLines.length > 0) {
    throw new Error('File contains excessively long lines that may indicate obfuscated content');
  }
}
