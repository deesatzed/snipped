
import { NextResponse } from 'next/server'

// Stub CSRF endpoint for single-user application
export async function GET() {
  return NextResponse.json({ 
    csrfToken: 'not-required-single-user',
    message: 'CSRF protection not needed for single-user application'
  })
}
