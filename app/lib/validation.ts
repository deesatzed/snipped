import { z } from 'zod';

// Input validation schemas
export const fileUploadSchema = z.object({
  file: z.instanceof(File).refine((file: File) => {
    // Validate file type
    const allowedTypes = ['.sql', '.txt'];
    const fileExtension = file.name.toLowerCase().slice(file.name.lastIndexOf('.'));
    return allowedTypes.includes(fileExtension);
  }, {
    message: 'Invalid file type. Only .sql and .txt files are allowed.'
  }).refine((file: File) => {
    // Validate file size (5MB limit)
    return file.size <= 5 * 1024 * 1024;
  }, {
    message: 'File too large. Maximum size is 5MB.'
  })
});

export const createSnippetSchema = z.object({
  title: z.string()
    .min(1, 'Title is required')
    .max(200, 'Title must be less than 200 characters')
    .regex(/^[^<>&"']*$/, 'Title contains invalid characters'),
  content: z.string()
    .min(1, 'Content is required')
    .max(100000, 'Content must be less than 100KB')
    .refine((content: string) => {
      // Basic SQL injection protection
      const dangerousPatterns = [
        /(\b(union|select|insert|update|delete|drop|create|alter)\b.*\binto\b)/i,
        /(--|#|\/\*|\*\/)/,
        /(<script|javascript:|vbscript:|onload=|onerror=)/i,
      ];
      return !dangerousPatterns.some(pattern => pattern.test(content));
    }, 'Content contains potentially dangerous SQL or script patterns'),
  fileName: z.string().optional(),
  fileSize: z.number().max(5 * 1024 * 1024, 'File size exceeds limit').optional(),
  sqlDialect: z.enum(['SQL Server 2014', 'PostgreSQL', 'MySQL']).optional(),
});

export const searchSnippetsSchema = z.object({
  searchTerm: z.string().max(100, 'Search term too long').optional(),
  category: z.string().max(50, 'Category name too long').optional(),
  complexity: z.enum(['low', 'medium', 'high']).optional(),
  sortBy: z.enum(['createdAt', 'title', 'viewCount']).optional(),
  sortOrder: z.enum(['asc', 'desc']).optional(),
  page: z.number().min(1).max(1000).optional(),
  limit: z.number().min(1).max(100).optional(),
});

export const updateSnippetSchema = z.object({
  title: z.string().min(1).max(200).optional(),
  content: z.string().min(1).max(100000).optional(),
  purpose: z.string().max(500).optional(),
  complexity: z.enum(['low', 'medium', 'high']).optional(),
});

// Rate limiting schema
export const rateLimitSchema = z.object({
  ip: z.string().ip(),
  endpoint: z.string(),
  method: z.enum(['GET', 'POST', 'PUT', 'DELETE']),
  timestamp: z.number(),
});

// Authentication schemas
export const loginSchema = z.object({
  email: z.string().email('Invalid email format'),
  password: z.string().min(8, 'Password must be at least 8 characters'),
});

export const registerSchema = z.object({
  email: z.string().email('Invalid email format'),
  password: z.string()
    .min(8, 'Password must be at least 8 characters')
    .regex(/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)/, 'Password must contain uppercase, lowercase, and number'),
  confirmPassword: z.string(),
}).refine((data: any) => data.password === data.confirmPassword, {
  message: 'Passwords do not match',
  path: ['confirmPassword'],
});

// CSRF token schema
export const csrfTokenSchema = z.object({
  token: z.string().min(32).max(128),
  timestamp: z.number(),
  ip: z.string().ip(),
});

// API response schemas
export const apiResponseSchema = z.object({
  success: z.boolean(),
  data: z.any().optional(),
  error: z.string().optional(),
  message: z.string().optional(),
});

export const paginatedResponseSchema = z.object({
  data: z.array(z.any()),
  total: z.number(),
  page: z.number(),
  limit: z.number(),
  totalPages: z.number(),
});
