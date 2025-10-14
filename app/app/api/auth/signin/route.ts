
import { NextResponse } from 'next/server'

// Stub sign-in endpoint for single-user application
export async function POST() {
  return NextResponse.json({ 
    message: 'Authentication not required for single-user application',
    success: true 
  })
}

export async function GET() {
  return NextResponse.json({ 
    message: 'Authentication not required for single-user application',
    success: true 
  })
}
