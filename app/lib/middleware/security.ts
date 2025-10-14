import { NextResponse } from 'next/server';
import type { NextRequest } from 'next/server';

// CSRF protection middleware
export function csrfProtection(request: NextRequest): NextResponse | null {
  // Skip CSRF for GET, HEAD, OPTIONS requests
  if (['GET', 'HEAD', 'OPTIONS'].includes(request.method)) {
    return null;
  }

  // Check for CSRF token in headers
  const csrfToken = request.headers.get('x-csrf-token');
  const origin = request.headers.get('origin');
  const referer = request.headers.get('referer');

  // For API routes, require CSRF token
  if (request.nextUrl.pathname.startsWith('/api/')) {
    if (!csrfToken) {
      return NextResponse.json(
        { error: 'CSRF token required', code: 'MISSING_CSRF_TOKEN' },
        { status: 403 }
      );
    }

    // In production, validate token against session
    // For now, accept any non-empty token (implement proper validation later)
    if (!csrfToken || csrfToken.length < 32) {
      return NextResponse.json(
        { error: 'Invalid CSRF token', code: 'INVALID_CSRF_TOKEN' },
        { status: 403 }
      );
    }
  }

  // Origin validation for sensitive operations
  if (request.nextUrl.pathname.startsWith('/api/admin/') ||
      request.nextUrl.pathname.startsWith('/api/upload')) {

    const allowedOrigins = [
      'http://localhost:3000',
      process.env.NEXTAUTH_URL,
      // Add production domains here
    ].filter(Boolean);

    if (origin && !allowedOrigins.includes(origin)) {
      return NextResponse.json(
        { error: 'Origin not allowed', code: 'INVALID_ORIGIN' },
        { status: 403 }
      );
    }
  }

  return null; // Continue to next middleware
}

// Security headers middleware
export function securityHeaders(request: NextRequest): NextResponse | null {
  // Create response with security headers
  const response = NextResponse.next();

  // Security headers
  response.headers.set('X-Frame-Options', 'DENY');
  response.headers.set('X-Content-Type-Options', 'nosniff');
  response.headers.set('Referrer-Policy', 'strict-origin-when-cross-origin');
  response.headers.set('Permissions-Policy', 'camera=(), microphone=(), geolocation=()');

  // Content Security Policy
  const csp = [
    "default-src 'self'",
    "script-src 'self' 'unsafe-inline' 'unsafe-eval'",
    "style-src 'self' 'unsafe-inline'",
    "img-src 'self' data: https:",
    "font-src 'self'",
    "connect-src 'self' https://api.openai.com",
    "frame-ancestors 'none'",
  ].join('; ');

  response.headers.set('Content-Security-Policy', csp);

  // HTTPS Strict Transport Security (only for HTTPS)
  if (request.nextUrl.protocol === 'https:') {
    response.headers.set('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
  }

  return response;
}

// Combined middleware
export function securityMiddleware(request: NextRequest): NextResponse | null {
  // Apply CSRF protection first
  const csrfResponse = csrfProtection(request);
  if (csrfResponse) {
    return csrfResponse;
  }

  // Apply security headers
  return securityHeaders(request);
}
