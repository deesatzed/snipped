/**
 * AI Service - Intelligent Clipboard Analysis
 * Uses local LLM (Ollama) or cloud fallback
 */

import { getOllamaClient } from './ollama-client';
import OpenAI from 'openai';

export interface Pattern {
  template: string;
  variables: Variable[];
  occurrences: number;
  confidence: number;
  description: string;
}

export interface Variable {
  name: string;
  type: string;
  defaultValue?: string;
  examples: string[];
}

export interface SnippetSuggestion {
  trigger: string;
  template: string;
  variables: Variable[];
  description: string;
  category: string;
}

export interface SemanticSearchResult {
  id: string;
  relevance: number;
  explanation: string;
}

export type AIProvider = 'ollama' | 'openai' | 'none';

export class AIService {
  private provider: AIProvider = 'none';
  private ollama = getOllamaClient();
  private openai?: OpenAI;

  constructor() {
    this.initializeProvider();
  }

  /**
   * Initialize AI provider (auto-detect best option)
   */
  private async initializeProvider(): Promise<void> {
    // Try Ollama first (local, privacy-first)
    const ollamaAvailable = await this.ollama.checkAvailability();
    if (ollamaAvailable) {
      this.provider = 'ollama';
      console.log('✓ AI Provider: Ollama (local)');
      return;
    }

    // Fallback to OpenAI if API key available
    if (process.env.OPENAI_API_KEY) {
      this.openai = new OpenAI({ apiKey: process.env.OPENAI_API_KEY });
      this.provider = 'openai';
      console.log('⚠ AI Provider: OpenAI (cloud fallback)');
      return;
    }

    // No AI available
    this.provider = 'none';
    console.log('⚠ AI Provider: None (using regex fallback)');
  }

  /**
   * Detect pattern from clipboard entries
   */
  async detectPattern(entries: string[]): Promise<Pattern | null> {
    if (entries.length < 2) {
      return null;
    }

    try {
      if (this.provider === 'ollama') {
        return await this.detectPatternOllama(entries);
      } else if (this.provider === 'openai') {
        return await this.detectPatternOpenAI(entries);
      } else {
        return this.detectPatternRegex(entries);
      }
    } catch (error) {
      console.error('Error detecting pattern:', error);
      // Fallback to regex
      return this.detectPatternRegex(entries);
    }
  }

  /**
   * Pattern detection using Ollama
   */
  private async detectPatternOllama(entries: string[]): Promise<Pattern | null> {
    const model = this.ollama.getRecommendedModel('pattern');
    
    // Ensure model is available
    if (!await this.ollama.hasModel(model)) {
      console.log(`Model ${model} not available, using regex fallback`);
      return this.detectPatternRegex(entries);
    }

    const prompt = `Analyze these clipboard entries and extract a pattern template:

${entries.map((e, i) => `${i + 1}. ${e}`).join('\n')}

Extract:
1. Common structure/template
2. Variable parts (mark as {{variableName}})
3. Variable types and examples

Respond in JSON format:
{
  "template": "...",
  "variables": [{"name": "...", "type": "...", "examples": ["..."]}],
  "description": "..."
}`;

    const response = await this.ollama.generate({
      model,
      prompt,
      temperature: 0.3,
      system: 'You are a pattern recognition expert. Analyze text and extract templates with variables.',
    });

    try {
      const result = JSON.parse(response.response);
      return {
        ...result,
        occurrences: entries.length,
        confidence: 0.85,
      };
    } catch (error) {
      console.error('Failed to parse Ollama response, using regex fallback');
      return this.detectPatternRegex(entries);
    }
  }

  /**
   * Pattern detection using OpenAI
   */
  private async detectPatternOpenAI(entries: string[]): Promise<Pattern | null> {
    if (!this.openai) return null;

    const response = await this.openai.chat.completions.create({
      model: 'gpt-4',
      messages: [
        {
          role: 'system',
          content: 'You are a pattern recognition expert. Analyze text and extract templates.',
        },
        {
          role: 'user',
          content: `Extract pattern from:\n${entries.join('\n')}`,
        },
      ],
      temperature: 0.3,
    });

    const content = response.choices[0]?.message?.content;
    if (!content) return null;

    try {
      const result = JSON.parse(content);
      return {
        ...result,
        occurrences: entries.length,
        confidence: 0.9,
      };
    } catch (error) {
      return this.detectPatternRegex(entries);
    }
  }

  /**
   * Regex-based pattern detection (fallback)
   */
  private detectPatternRegex(entries: string[]): Pattern | null {
    if (entries.length < 2) return null;

    // Find common prefix and suffix
    const first = entries[0];
    const last = entries[entries.length - 1];

    let prefixLen = 0;
    while (prefixLen < first.length && prefixLen < last.length) {
      if (first[prefixLen] !== last[prefixLen]) break;
      prefixLen++;
    }

    let suffixLen = 0;
    while (suffixLen < first.length - prefixLen && suffixLen < last.length - prefixLen) {
      if (first[first.length - 1 - suffixLen] !== last[last.length - 1 - suffixLen]) break;
      suffixLen++;
    }

    const prefix = first.substring(0, prefixLen);
    const suffix = first.substring(first.length - suffixLen);

    // Extract variable parts
    const variables: Variable[] = [];
    const examples: string[] = [];

    entries.forEach(entry => {
      const variable = entry.substring(prefixLen, entry.length - suffixLen);
      if (variable && !examples.includes(variable)) {
        examples.push(variable);
      }
    });

    if (examples.length > 1) {
      variables.push({
        name: 'value',
        type: 'string',
        examples: examples.slice(0, 3),
      });
    }

    const template = prefix + '{{value}}' + suffix;

    return {
      template,
      variables,
      occurrences: entries.length,
      confidence: 0.6,
      description: `Pattern with ${variables.length} variable(s)`,
    };
  }

  /**
   * Generate smart snippet suggestion
   */
  async generateSnippet(content: string, context?: { type: string; language?: string }): Promise<SnippetSuggestion | null> {
    try {
      if (this.provider === 'ollama') {
        return await this.generateSnippetOllama(content, context);
      } else if (this.provider === 'openai') {
        return await this.generateSnippetOpenAI(content, context);
      } else {
        return this.generateSnippetSimple(content, context);
      }
    } catch (error) {
      console.error('Error generating snippet:', error);
      return this.generateSnippetSimple(content, context);
    }
  }

  /**
   * Generate snippet using Ollama
   */
  private async generateSnippetOllama(content: string, context?: any): Promise<SnippetSuggestion | null> {
    const model = this.ollama.getRecommendedModel('snippet');
    
    if (!await this.ollama.hasModel(model)) {
      return this.generateSnippetSimple(content, context);
    }

    const prompt = `Create a text expansion snippet from this content:

${content}

Generate:
1. A short trigger word (2-5 chars, lowercase, no spaces)
2. Template with {{variables}} for dynamic parts
3. Variable definitions with types
4. Brief description
5. Category

Respond in JSON:
{
  "trigger": "...",
  "template": "...",
  "variables": [{"name": "...", "type": "...", "defaultValue": "..."}],
  "description": "...",
  "category": "..."
}`;

    const response = await this.ollama.generate({
      model,
      prompt,
      temperature: 0.5,
      system: 'You are an expert at creating text expansion snippets.',
    });

    try {
      return JSON.parse(response.response);
    } catch (error) {
      return this.generateSnippetSimple(content, context);
    }
  }

  /**
   * Generate snippet using OpenAI
   */
  private async generateSnippetOpenAI(content: string, context?: any): Promise<SnippetSuggestion | null> {
    if (!this.openai) return null;

    const response = await this.openai.chat.completions.create({
      model: 'gpt-4',
      messages: [
        { role: 'system', content: 'Create text expansion snippets.' },
        { role: 'user', content: `Create snippet from: ${content}` },
      ],
      temperature: 0.5,
    });

    const result = response.choices[0]?.message?.content;
    return result ? JSON.parse(result) : null;
  }

  /**
   * Simple snippet generation (fallback)
   */
  private generateSnippetSimple(content: string, context?: any): SnippetSuggestion {
    // Generate trigger from first letters
    const words = content.split(/\s+/).filter(w => w.length > 0);
    const trigger = words
      .slice(0, 3)
      .map(w => w[0].toLowerCase())
      .join('');

    return {
      trigger: trigger || 'snip',
      template: content,
      variables: [],
      description: `Snippet from clipboard`,
      category: context?.type || 'text',
    };
  }

  /**
   * Natural language search
   */
  async semanticSearch(query: string, entries: any[]): Promise<SemanticSearchResult[]> {
    // For now, simple keyword matching
    // TODO: Implement embeddings-based search
    const keywords = query.toLowerCase().split(/\s+/);
    
    return entries
      .map(entry => {
        const content = entry.content.toLowerCase();
        const matches = keywords.filter(k => content.includes(k)).length;
        const relevance = matches / keywords.length;
        
        return {
          id: entry.id,
          relevance,
          explanation: `Matches ${matches}/${keywords.length} keywords`,
        };
      })
      .filter(r => r.relevance > 0)
      .sort((a, b) => b.relevance - a.relevance);
  }

  /**
   * Get provider status
   */
  getProviderStatus(): { provider: AIProvider; available: boolean } {
    return {
      provider: this.provider,
      available: this.provider !== 'none',
    };
  }

  /**
   * Switch provider
   */
  async setProvider(provider: AIProvider): Promise<boolean> {
    if (provider === 'ollama') {
      const available = await this.ollama.checkAvailability();
      if (available) {
        this.provider = 'ollama';
        return true;
      }
      return false;
    }

    if (provider === 'openai') {
      if (process.env.OPENAI_API_KEY) {
        this.openai = new OpenAI({ apiKey: process.env.OPENAI_API_KEY });
        this.provider = 'openai';
        return true;
      }
      return false;
    }

    this.provider = 'none';
    return true;
  }
}

// Singleton
let aiServiceInstance: AIService | null = null;

export function getAIService(): AIService {
  if (!aiServiceInstance) {
    aiServiceInstance = new AIService();
  }
  return aiServiceInstance;
}

export default AIService;
