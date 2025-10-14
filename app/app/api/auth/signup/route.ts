
import { NextResponse } from 'next/server'

// Stub authentication endpoint for single-user application
export async function POST() {
  return NextResponse.json({ 
    message: 'Authentication not required for single-user application',
    success: true 
  })
}
