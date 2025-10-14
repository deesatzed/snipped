
import { NextRequest, NextResponse } from 'next/server'
import { PrismaClient } from '@prisma/client'

const prisma = new PrismaClient()

function maskApiKey(key?: string | null) {
  if (!key) return ''
  const len = key.length
  const start = key.slice(0, 3)
  const end = key.slice(-4)
  return `${start}***${end}`
}

export async function GET() {
  try {
    const config = await prisma.configuration.findFirst({
      where: { key: 'gpt5_settings' }
    })
    // Determine API key source: environment takes precedence
    const envKey = process.env.OPENAI_API_KEY || ''
    const envModel = process.env.LLM_MODEL || 'gpt-5'
    if (envKey) {
      const base = config ? JSON.parse(config.value) : {}
      return NextResponse.json({
        ...base,
        apiKey: '', // do not leak
        apiKeySource: 'env',
        apiKeyMasked: maskApiKey(envKey),
        model: base?.model || envModel,
        modelSource: base?.model ? 'db' : 'env',
        effectiveModel: base?.model || envModel,
      })
    }

    // Otherwise, fall back to stored key (if present)
    const storedKeyConfig = await prisma.configuration.findFirst({ where: { key: 'openai_api_key' } })
    const masked = maskApiKey(storedKeyConfig?.value)
    const base = config ? JSON.parse(config.value) : {}
    return NextResponse.json({
      ...base,
      apiKey: '', // do not leak
      apiKeySource: storedKeyConfig?.value ? 'db' : 'none',
      apiKeyMasked: masked,
      model: base?.model || envModel,
      modelSource: base?.model ? 'db' : 'env',
      effectiveModel: base?.model || envModel,
    })
  } catch (error) {
    console.error('Failed to load config:', error)
    return NextResponse.json({ error: 'Failed to load configuration' }, { status: 500 })
  }
}

export async function POST(request: NextRequest) {
  try {
    const configData = await request.json()
    
    // Encrypt the API key before storing (in production, use proper encryption)
    const configToStore = {
      ...configData,
      apiKey: configData.apiKey ? '***encrypted***' : '' // In production, encrypt this
    }

    await prisma.configuration.upsert({
      where: { key: 'gpt5_settings' },
      update: { 
        value: JSON.stringify(configToStore),
        updatedAt: new Date()
      },
      create: { 
        key: 'gpt5_settings',
        value: JSON.stringify(configToStore)
      }
    })

    // Also store the actual API key in environment or secure storage
    // For now, we'll store it in a separate record (in production, use proper secrets management)
    if (configData.apiKey) {
      await prisma.configuration.upsert({
        where: { key: 'openai_api_key' },
        update: { 
          value: configData.apiKey,
          updatedAt: new Date()
        },
        create: { 
          key: 'openai_api_key',
          value: configData.apiKey
        }
      })
    }

    return NextResponse.json({ success: true })
  } catch (error) {
    console.error('Failed to save config:', error)
    return NextResponse.json({ error: 'Failed to save configuration' }, { status: 500 })
  }
}
