import { NextRequest, NextResponse } from 'next/server'
import OpenAI from 'openai'
import { PrismaClient } from '@prisma/client'

const prisma = new PrismaClient()

export async function POST(request: NextRequest) {
  try {
    const { query } = await request.json()
    
    if (!query || typeof query !== 'string') {
      return NextResponse.json({ error: 'Query is required' }, { status: 400 })
    }

    // Get all available snippets
    const snippets = await prisma.snippet.findMany({
      select: {
        id: true,
        title: true,
        purpose: true,
        content: true,
        uploadedAt: true
      },
      orderBy: { uploadedAt: 'desc' }
    })

    if (snippets.length === 0) {
      return NextResponse.json({
        query,
        snippets: [],
        explanation: 'No snippets available in the library. Please upload some SQL files first.'
      })
    }

    // Use GPT-5 to analyze the query and recommend snippets
    const client = new OpenAI({ apiKey: process.env.OPENAI_API_KEY })
    
    const systemPrompt = `You are an expert Healthcare EHR T-SQL assistant. Given a user's natural language query and a library of available SQL snippets, you must:

1. Understand the user's healthcare analytics need
2. Select the most relevant snippets from the library
3. Explain how these snippets address the user's request
4. Provide guidance on combining or modifying the snippets

Available snippet library:
${snippets.map(s => `
ID: ${s.id}
Title: ${s.title}
Purpose: ${s.purpose || 'No purpose specified'}
Content Preview: ${s.content.substring(0, 200)}...
`).join('\n')}

Respond with JSON in this exact format:
{
  "explanation": "Clear explanation of how the selected snippets address the user's need",
  "recommended_snippet_ids": ["id1", "id2", "id3"],
  "combination_guidance": "Instructions on how to combine or modify the snippets",
  "additional_considerations": "Any important notes about performance, data requirements, etc."
}`

    const userPrompt = `User Query: "${query}"

Please analyze this healthcare analytics request and recommend the most appropriate snippets from the library. Focus on:
- Clinical relevance and accuracy
- Performance considerations for healthcare data volumes
- Proper SQL Server 2014 compatibility
- Healthcare-specific best practices`

    const response = await client.chat.completions.create({
      model: process.env.LLM_MODEL || 'gpt-5',
      messages: [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: userPrompt }
      ],
      max_completion_tokens: 1500,
      temperature: 0.3,
      response_format: { type: 'json_object' }
    })

    const aiResponse = JSON.parse(response.choices[0]?.message?.content || '{}')
    
    // Get the recommended snippets
    const recommendedSnippets = snippets.filter(s => 
      aiResponse.recommended_snippet_ids?.includes(s.id)
    )

    // If no specific recommendations, fall back to keyword matching
    if (recommendedSnippets.length === 0) {
      const queryLower = query.toLowerCase()
      const keywordMatches = snippets.filter(s =>
        s.title.toLowerCase().includes(queryLower) ||
        (s.purpose && s.purpose.toLowerCase().includes(queryLower)) ||
        s.content.toLowerCase().includes(queryLower)
      ).slice(0, 3)
      
      return NextResponse.json({
        query,
        snippets: keywordMatches,
        explanation: `Found ${keywordMatches.length} snippets matching your keywords. Consider these as starting points for your analysis.`,
        combination_guidance: aiResponse.combination_guidance || 'Review each snippet and adapt the SQL to your specific requirements.',
        additional_considerations: aiResponse.additional_considerations || 'Ensure proper indexing and test with your data volumes.'
      })
    }

    return NextResponse.json({
      query,
      snippets: recommendedSnippets,
      explanation: aiResponse.explanation || 'Selected snippets based on your healthcare analytics requirements.',
      combination_guidance: aiResponse.combination_guidance || 'Combine these snippets by adapting the WHERE clauses and JOIN conditions to your specific use case.',
      additional_considerations: aiResponse.additional_considerations || 'Test thoroughly with your healthcare data and ensure HIPAA compliance.'
    })

  } catch (error) {
    console.error('Use case query error:', error)
    return NextResponse.json(
      { error: 'Failed to process use case query' },
      { status: 500 }
    )
  } finally {
    await prisma.$disconnect()
  }
}
