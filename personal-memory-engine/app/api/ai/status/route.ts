/**
 * AI Status API
 * Check availability of AI providers (Ollama, OpenAI)
 */

import { NextRequest, NextResponse } from 'next/server';
import { getOllamaClient } from '../../../../services/ollama-client';
import { getAIService } from '../../../../services/ai-service';

/**
 * GET /api/ai/status
 * Get AI provider status and available models
 */
export async function GET(request: NextRequest) {
  try {
    const ollama = getOllamaClient();
    const aiService = getAIService();

    // Check Ollama availability
    const ollamaAvailable = await ollama.checkAvailability();
    const models = ollamaAvailable ? await ollama.listModels() : [];

    // Check OpenAI availability
    const openaiAvailable = !!process.env.OPENAI_API_KEY;

    // Get current provider
    const providerStatus = aiService.getProviderStatus();

    return NextResponse.json({
      providers: {
        ollama: {
          available: ollamaAvailable,
          models: models.map(m => ({
            name: m.name,
            size: m.size,
          })),
          recommended: {
            patterns: ollama.getRecommendedModel('pattern'),
            snippets: ollama.getRecommendedModel('snippet'),
            search: ollama.getRecommendedModel('search'),
            code: ollama.getRecommendedModel('code'),
          },
        },
        openai: {
          available: openaiAvailable,
          models: openaiAvailable ? ['gpt-4', 'gpt-3.5-turbo'] : [],
        },
      },
      current: providerStatus,
      recommendations: {
        install: !ollamaAvailable ? {
          message: 'Install Ollama for 100% local AI (privacy-first)',
          url: 'https://ollama.ai',
          commands: {
            mac: 'brew install ollama',
            linux: 'curl https://ollama.ai/install.sh | sh',
            windows: 'Download from ollama.ai',
          },
        } : null,
        pullModels: ollamaAvailable && models.length === 0 ? {
          message: 'Pull recommended models for best experience',
          commands: [
            'ollama pull phi3:mini',
            'ollama pull llama3.2:3b',
          ],
        } : null,
      },
    });
  } catch (error) {
    console.error('Error getting AI status:', error);
    return NextResponse.json(
      { error: 'Internal server error' },
      { status: 500 }
    );
  }
}

/**
 * POST /api/ai/status
 * Update AI provider settings
 */
export async function POST(request: NextRequest) {
  try {
    const body = await request.json();
    const { provider, action, model } = body;

    const ollama = getOllamaClient();
    const aiService = getAIService();

    // Switch provider
    if (action === 'setProvider') {
      const success = await aiService.setProvider(provider);
      return NextResponse.json({ success, provider });
    }

    // Pull model
    if (action === 'pullModel' && model) {
      await ollama.pullModel(model);
      return NextResponse.json({ success: true, model });
    }

    return NextResponse.json(
      { error: 'Invalid action' },
      { status: 400 }
    );
  } catch (error) {
    console.error('Error updating AI status:', error);
    return NextResponse.json(
      { error: 'Internal server error' },
      { status: 500 }
    );
  }
}
