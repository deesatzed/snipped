import { NextRequest, NextResponse } from 'next/server';
import { logWarn, logDebug } from './logger';

// In-memory rate limiting store (use Redis in production)
interface RateLimitEntry {
  count: number;
  resetTime: number;
}

const rateLimitStore = new Map<string, RateLimitEntry>();

export interface RateLimitConfig {
  windowMs: number; // Time window in milliseconds
  maxRequests: number; // Maximum requests per window
  skipSuccessfulRequests?: boolean; // Skip rate limiting for successful responses
  skipFailedRequests?: boolean; // Skip rate limiting for failed responses
}

const DEFAULT_CONFIG: RateLimitConfig = {
  windowMs: 15 * 60 * 1000, // 15 minutes
  maxRequests: 100, // 100 requests per 15 minutes
  skipSuccessfulRequests: false,
  skipFailedRequests: false,
};

export function createRateLimit(config: Partial<RateLimitConfig> = {}) {
  const finalConfig = { ...DEFAULT_CONFIG, ...config };

  return function rateLimitMiddleware(
    handler: (request: NextRequest) => Promise<NextResponse>
  ) {
    return async function wrappedHandler(request: NextRequest): Promise<NextResponse> {
      const ip = getClientIP(request);
      const key = `${ip}:${request.nextUrl.pathname}`;
      const now = Date.now();

      // Get or create rate limit entry
      let entry = rateLimitStore.get(key);
      if (!entry || now > entry.resetTime) {
        entry = {
          count: 0,
          resetTime: now + finalConfig.windowMs,
        };
      }

      // Check if limit exceeded
      if (entry.count >= finalConfig.maxRequests) {
        const resetIn = Math.ceil((entry.resetTime - now) / 1000);

        logWarn('Rate limit exceeded', {
          ip,
          endpoint: request.nextUrl.pathname,
          count: entry.count,
          maxRequests: finalConfig.maxRequests,
          resetIn,
        });

        return NextResponse.json(
          {
            error: 'Too many requests',
            message: `Rate limit exceeded. Try again in ${resetIn} seconds.`,
            retryAfter: resetIn,
            code: 'RATE_LIMIT_EXCEEDED'
          },
          {
            status: 429,
            headers: {
              'Retry-After': resetIn.toString(),
              'X-RateLimit-Limit': finalConfig.maxRequests.toString(),
              'X-RateLimit-Remaining': '0',
              'X-RateLimit-Reset': entry.resetTime.toString(),
            },
          }
        );
      }

      // Execute the handler
      let response: NextResponse;
      try {
        response = await handler(request);

        // Skip rate limiting for successful requests if configured
        if (finalConfig.skipSuccessfulRequests && response.status < 400) {
          logDebug('Skipping rate limit for successful request', { ip, endpoint: request.nextUrl.pathname });
          return response;
        }

        // Skip rate limiting for failed requests if configured
        if (finalConfig.skipFailedRequests && response.status >= 400) {
          logDebug('Skipping rate limit for failed request', { ip, endpoint: request.nextUrl.pathname, status: response.status });
          return response;
        }
      } catch (error) {
        // On handler error, still count towards rate limit
        entry.count++;
        rateLimitStore.set(key, entry);

        throw error; // Re-throw to be handled by outer error boundary
      }

      // Increment counter and update store
      entry.count++;
      rateLimitStore.set(key, entry);

      // Add rate limit headers to response
      const remaining = Math.max(0, finalConfig.maxRequests - entry.count);
      const resetIn = Math.ceil((entry.resetTime - now) / 1000);

      // Clone response to add headers
      const responseClone = new Response(response.body, {
        status: response.status,
        statusText: response.statusText,
        headers: response.headers,
      });

      responseClone.headers.set('X-RateLimit-Limit', finalConfig.maxRequests.toString());
      responseClone.headers.set('X-RateLimit-Remaining', remaining.toString());
      responseClone.headers.set('X-RateLimit-Reset', entry.resetTime.toString());

      logDebug('Rate limit applied', {
        ip,
        endpoint: request.nextUrl.pathname,
        count: entry.count,
        remaining,
        resetIn,
      });

      return responseClone as NextResponse;
    };
  };
}

// Specialized rate limits for different endpoints
export const uploadRateLimit = createRateLimit({
  windowMs: 60 * 1000, // 1 minute
  maxRequests: 10, // 10 uploads per minute
});

export const apiRateLimit = createRateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  maxRequests: 100, // 100 requests per 15 minutes
});

export const searchRateLimit = createRateLimit({
  windowMs: 60 * 1000, // 1 minute
  maxRequests: 30, // 30 searches per minute
});

// Get client IP address
function getClientIP(request: NextRequest): string {
  // Check various headers for IP address
  const forwarded = request.headers.get('x-forwarded-for');
  const realIP = request.headers.get('x-real-ip');
  const clientIP = request.headers.get('x-client-ip');

  // Use the first available IP
  const ip = forwarded?.split(',')[0]?.trim() ||
             realIP ||
             clientIP ||
             'unknown';

  return ip;
}

// Clean up expired entries (call periodically)
export function cleanupRateLimitStore() {
  const now = Date.now();
  let cleaned = 0;

  for (const [key, entry] of rateLimitStore.entries()) {
    if (now > entry.resetTime) {
      rateLimitStore.delete(key);
      cleaned++;
    }
  }

  if (cleaned > 0) {
    logDebug('Rate limit store cleaned', { entriesRemoved: cleaned });
  }
}

// Get rate limit stats for monitoring
export function getRateLimitStats() {
  const now = Date.now();
  const stats = {
    totalEntries: rateLimitStore.size,
    activeEntries: 0,
    expiredEntries: 0,
    totalRequests: 0,
  };

  for (const entry of rateLimitStore.values()) {
    if (now > entry.resetTime) {
      stats.expiredEntries++;
    } else {
      stats.activeEntries++;
      stats.totalRequests += entry.count;
    }
  }

  return stats;
}

// Run cleanup every 5 minutes
if (typeof globalThis !== 'undefined') {
  setInterval(cleanupRateLimitStore, 5 * 60 * 1000);
}

// Test-compatible rate limit API
interface RateLimitOptions {
  interval: number;  // Time window in milliseconds
  uniqueTokenPerInterval?: number;  // Not used but accepted for compatibility
}

interface RateLimitResult {
  success: boolean;
  remaining: number;
  reset?: number;
}

export function rateLimit(options: RateLimitOptions) {
  const store = new Map<string, RateLimitEntry>();
  
  return {
    check: async (identifier: string, limit: number): Promise<RateLimitResult> => {
      const now = Date.now();
      let entry = store.get(identifier);
      
      // Create or reset entry if expired
      if (!entry || now > entry.resetTime) {
        entry = {
          count: 0,
          resetTime: now + options.interval
        };
        store.set(identifier, entry);
      }
      
      // Check if limit exceeded
      if (entry.count >= limit) {
        return {
          success: false,
          remaining: 0,
          reset: entry.resetTime
        };
      }
      
      // Increment and allow
      entry.count++;
      store.set(identifier, entry);
      
      return {
        success: true,
        remaining: limit - entry.count,
        reset: entry.resetTime
      };
    }
  };
}
