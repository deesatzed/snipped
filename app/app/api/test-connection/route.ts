
import { NextRequest, NextResponse } from 'next/server'
import { PrismaClient } from '@prisma/client'

const prisma = new PrismaClient()

export async function POST(request: NextRequest) {
  try {
    const body = await request.json().catch(() => ({}))
    const { apiKey: providedKey, model } = body

    // Determine API key precedence: ENV > provided > DB
    let apiKey = process.env.OPENAI_API_KEY || ''
    if (!apiKey && providedKey) apiKey = providedKey
    if (!apiKey) {
      const storedKeyConfig = await prisma.configuration.findFirst({ where: { key: 'openai_api_key' } })
      if (storedKeyConfig?.value) apiKey = storedKeyConfig.value
    }

    if (!apiKey) {
      return NextResponse.json(
        { error: 'API key is required. Configure it in Settings or set OPENAI_API_KEY.' },
        { status: 400 }
      )
    }

    const chosenModel = model || process.env.LLM_MODEL || 'gpt-5'

    // Make a minimal non-streaming test call to OpenAI
    let response = await fetch('https://api.openai.com/v1/chat/completions', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        model: chosenModel,
        messages: [
          { role: 'system', content: 'You are a diagnostic assistant.' },
          { role: 'user', content: 'Reply with OK.' }
        ],
        max_tokens: 5,
        reasoning_effort: 'minimal'
      }),
    })
    // Fallback: try /responses endpoint if chat/completions not available for this model
    if (!response.ok && (response.status === 404 || response.status === 400)) {
      response = await fetch('https://api.openai.com/v1/responses', {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${apiKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          model: chosenModel,
          input: 'Reply with OK.',
          reasoning: { effort: 'minimal' },
          text: { verbosity: 'low' }
        }),
      })
    }

    if (!response.ok) {
      let err: any = {}
      try { err = await response.json() } catch {}
      return NextResponse.json(
        { error: err?.error?.message || `API connection failed (${response.status})` },
        { status: response.status }
      )
    }

    return NextResponse.json({ success: true, model: chosenModel, message: 'Connection successful' })
  } catch (error) {
    console.error('Connection test failed:', error)
    return NextResponse.json(
      { error: 'Network error or invalid API configuration' },
      { status: 500 }
    )
  } finally {
    await prisma.$disconnect()
  }
}
