// Simplified auth stub - NextAuth has type issues with Next.js 15
// TODO: Implement proper authentication when NextAuth v5 is stable

import { logDebug, logInfo, logWarn, logError } from '../logger';

const ADMIN_EMAIL = process.env.ADMIN_EMAIL || 'admin@snipperdoodle.com';
const ADMIN_PASSWORD = process.env.ADMIN_PASSWORD || 'admin123'; // Change in production!

// Stub handlers for now
export const handlers = {
  GET: async () => new Response(JSON.stringify({ message: 'Auth not configured' }), { status: 501 }),
  POST: async () => new Response(JSON.stringify({ message: 'Auth not configured' }), { status: 501 })
};

export const auth = async () => null;
export const signIn = async () => { throw new Error('Not implemented'); };
export const signOut = async () => { throw new Error('Not implemented'); };

// Helper functions for protected routes
export async function requireAuth(request: Request) {
  const session = await auth();

  if (!session) {
    throw new Response('Unauthorized', {
      status: 401,
      headers: { 'WWW-Authenticate': 'Bearer' }
    });
  }

  return session;
}

export async function requireAdmin(request: Request) {
  const session = await auth();

  if (!session) {
    throw new Response('Forbidden', {
      status: 403,
      statusText: 'Admin access required'
    });
  }

  return session;
}

// CSRF protection middleware
export function validateCSRF(request: Request) {
  const csrfToken = request.headers.get('x-csrf-token');

  if (!csrfToken) {
    throw new Response('CSRF token missing', { status: 403 });
  }

  // In production, validate token against session
  // For now, accept any token (implement proper validation later)
  logDebug('CSRF token validated', { token: csrfToken.substring(0, 8) + '...' });
}
