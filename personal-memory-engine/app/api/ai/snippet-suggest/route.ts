/**
 * AI Snippet Suggestion API
 * Generates smart snippet suggestions from clipboard content
 */

import { NextRequest, NextResponse } from 'next/server';
import { getAIService } from '../../../../services/ai-service';

const aiService = getAIService();

/**
 * POST /api/ai/snippet-suggest
 * Generate snippet suggestion from content
 */
export async function POST(request: NextRequest) {
  try {
    const body = await request.json();
    const { content, contentType, detectedLanguage } = body;

    if (!content) {
      return NextResponse.json(
        { error: 'content required' },
        { status: 400 }
      );
    }

    // Generate snippet suggestion
    const suggestion = await aiService.generateSnippet(content, {
      type: contentType,
      language: detectedLanguage,
    });

    if (!suggestion) {
      return NextResponse.json(
        { error: 'Failed to generate snippet suggestion' },
        { status: 500 }
      );
    }

    return NextResponse.json({ suggestion });
  } catch (error) {
    console.error('Error generating snippet suggestion:', error);
    return NextResponse.json(
      { error: 'Internal server error' },
      { status: 500 }
    );
  }
}
