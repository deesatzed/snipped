/**
 * Memory Analyzer - Core AI analysis engine for personal memory pattern extraction
 * 
 * This module handles:
 * - Pattern extraction from individual memories
 * - Longitudinal analysis across multiple memories
 * - Insight generation based on pattern evolution
 * - Multi-dimensional tagging
 */

import OpenAI from 'openai';
import fs from 'fs/promises';
import path from 'path';

// Types
export interface MemoryAnalysisResult {
  coreInsight: string;
  extractedPattern: string;
  emotionalTone: string;
  emotionalIntensity: 'low' | 'medium' | 'high';
  cognitiveType: string;
  complexityScore: number;
  significanceScore: number;
  confidenceScore: number;
  tags: MemoryTag[];
  relatedPatterns: RelatedPattern[];
  connections: PatternConnection[];
  actionableInsights: ActionableInsight[];
}

export interface MemoryTag {
  name: string;
  category: 'emotional' | 'cognitive' | 'behavioral' | 'temporal' | 'contextual';
  confidence: number;
}

export interface RelatedPattern {
  patternType: 'recurring-theme' | 'decision-pattern' | 'emotional-pattern' | 'behavioral-pattern';
  description: string;
  isNew: boolean;
  frequency: number;
  significance: number;
}

export interface PatternConnection {
  type: 'causes' | 'correlates-with' | 'leads-to' | 'conflicts-with';
  description: string;
}

export interface ActionableInsight {
  insight: string;
  priority: 'low' | 'medium' | 'high';
}

export interface InsightGenerationResult {
  insights: GeneratedInsight[];
}

export interface GeneratedInsight {
  title: string;
  description: string;
  insightType: 'trend' | 'connection' | 'behavioral' | 'emotional' | 'warning' | 'celebration' | 'recommendation';
  significance: number;
  actionable: boolean;
  priority: 'low' | 'medium' | 'high';
  timeframe: {
    start: string;
    end: string;
    duration: string;
  };
  supportingData: {
    patternCount: number;
    memoryCount: number;
    frequency: string;
    trend: string;
    changePercent: number;
  };
  relatedPatterns: string[];
  relatedMemories: string[];
  recommendations: Recommendation[];
  visualizationSuggestion: string;
}

export interface Recommendation {
  action: string;
  rationale: string;
  difficulty: 'easy' | 'medium' | 'hard';
  expectedImpact: 'low' | 'medium' | 'high';
}

export class MemoryAnalyzer {
  private openai: OpenAI;
  private extractionPrompt: string | null = null;
  private insightPrompt: string | null = null;

  constructor(apiKey?: string) {
    this.openai = new OpenAI({
      apiKey: apiKey || process.env.OPENAI_API_KEY,
    });
  }

  /**
   * Load AI prompts from files
   */
  private async loadPrompts(): Promise<void> {
    if (!this.extractionPrompt) {
      const extractionPath = path.join(process.cwd(), 'personal-memory-engine', 'prompts', 'extract_memory_patterns.txt');
      this.extractionPrompt = await fs.readFile(extractionPath, 'utf-8');
    }

    if (!this.insightPrompt) {
      const insightPath = path.join(process.cwd(), 'personal-memory-engine', 'prompts', 'generate_insights.txt');
      this.insightPrompt = await fs.readFile(insightPath, 'utf-8');
    }
  }

  /**
   * Analyze a single memory entry and extract patterns
   */
  async analyzeMemory(
    memoryContent: string,
    memoryTitle: string,
    previousPatterns?: RelatedPattern[]
  ): Promise<MemoryAnalysisResult> {
    await this.loadPrompts();

    const userMessage = `
MEMORY TITLE: ${memoryTitle}

MEMORY CONTENT:
${memoryContent}

${previousPatterns && previousPatterns.length > 0 ? `
PREVIOUSLY IDENTIFIED PATTERNS (for deduplication):
${JSON.stringify(previousPatterns, null, 2)}
` : ''}

Please analyze this memory entry and extract patterns following the framework provided in the system prompt.
`;

    try {
      const response = await this.openai.chat.completions.create({
        model: process.env.LLM_MODEL || 'gpt-4',
        messages: [
          { role: 'system', content: this.extractionPrompt! },
          { role: 'user', content: userMessage }
        ],
        response_format: { type: 'json_object' },
        temperature: 0.3, // Lower temperature for more consistent analysis
      });

      const result = JSON.parse(response.choices[0].message.content || '{}');
      return result as MemoryAnalysisResult;
    } catch (error) {
      console.error('Error analyzing memory:', error);
      throw new Error(`Memory analysis failed: ${error instanceof Error ? error.message : 'Unknown error'}`);
    }
  }

  /**
   * Generate insights from a collection of memories and patterns
   */
  async generateInsights(
    memories: Array<{ id: string; title: string; content: string; originalDate: Date; analysisResult?: MemoryAnalysisResult }>,
    patterns: Array<{ id: string; description: string; frequency: number; firstSeen: Date; lastSeen: Date }>,
    timeframeStart: Date,
    timeframeEnd: Date
  ): Promise<InsightGenerationResult> {
    await this.loadPrompts();

    const userMessage = `
TIMEFRAME: ${timeframeStart.toISOString()} to ${timeframeEnd.toISOString()}

MEMORY SUMMARY:
- Total memories: ${memories.length}
- Date range: ${memories.length > 0 ? `${new Date(Math.min(...memories.map(m => m.originalDate.getTime()))).toISOString()} to ${new Date(Math.max(...memories.map(m => m.originalDate.getTime()))).toISOString()}` : 'N/A'}

IDENTIFIED PATTERNS:
${JSON.stringify(patterns.map(p => ({
  id: p.id,
  description: p.description,
  frequency: p.frequency,
  firstSeen: p.firstSeen.toISOString(),
  lastSeen: p.lastSeen.toISOString(),
  duration: Math.floor((p.lastSeen.getTime() - p.firstSeen.getTime()) / (1000 * 60 * 60 * 24)) + ' days'
})), null, 2)}

MEMORY SAMPLES (most recent 10):
${JSON.stringify(memories.slice(-10).map(m => ({
  id: m.id,
  title: m.title,
  date: m.originalDate.toISOString(),
  coreInsight: m.analysisResult?.coreInsight,
  emotionalTone: m.analysisResult?.emotionalTone,
  tags: m.analysisResult?.tags?.map(t => t.name)
})), null, 2)}

Please generate insights following the framework provided in the system prompt. Focus on the most significant and actionable insights.
`;

    try {
      const response = await this.openai.chat.completions.create({
        model: process.env.LLM_MODEL || 'gpt-4',
        messages: [
          { role: 'system', content: this.insightPrompt! },
          { role: 'user', content: userMessage }
        ],
        response_format: { type: 'json_object' },
        temperature: 0.4, // Slightly higher for creative insight generation
      });

      const result = JSON.parse(response.choices[0].message.content || '{}');
      return result as InsightGenerationResult;
    } catch (error) {
      console.error('Error generating insights:', error);
      throw new Error(`Insight generation failed: ${error instanceof Error ? error.message : 'Unknown error'}`);
    }
  }

  /**
   * Batch analyze multiple memories
   */
  async batchAnalyzeMemories(
    memories: Array<{ id: string; title: string; content: string }>,
    previousPatterns?: RelatedPattern[]
  ): Promise<Map<string, MemoryAnalysisResult>> {
    const results = new Map<string, MemoryAnalysisResult>();

    // Process in batches to avoid rate limits
    const batchSize = 5;
    for (let i = 0; i < memories.length; i += batchSize) {
      const batch = memories.slice(i, i + batchSize);
      
      const batchPromises = batch.map(memory =>
        this.analyzeMemory(memory.content, memory.title, previousPatterns)
          .then(result => ({ id: memory.id, result }))
          .catch(error => {
            console.error(`Failed to analyze memory ${memory.id}:`, error);
            return null;
          })
      );

      const batchResults = await Promise.all(batchPromises);
      
      batchResults.forEach(item => {
        if (item) {
          results.set(item.id, item.result);
        }
      });

      // Small delay between batches to respect rate limits
      if (i + batchSize < memories.length) {
        await new Promise(resolve => setTimeout(resolve, 1000));
      }
    }

    return results;
  }

  /**
   * Extract unique tags from analysis results
   */
  extractUniqueTags(analysisResults: MemoryAnalysisResult[]): Map<string, MemoryTag> {
    const tagMap = new Map<string, MemoryTag>();

    analysisResults.forEach(result => {
      result.tags?.forEach(tag => {
        if (!tagMap.has(tag.name) || (tagMap.get(tag.name)!.confidence < tag.confidence)) {
          tagMap.set(tag.name, tag);
        }
      });
    });

    return tagMap;
  }

  /**
   * Consolidate patterns from multiple analysis results
   */
  consolidatePatterns(analysisResults: MemoryAnalysisResult[]): Map<string, RelatedPattern> {
    const patternMap = new Map<string, RelatedPattern>();

    analysisResults.forEach(result => {
      result.relatedPatterns?.forEach(pattern => {
        const key = `${pattern.patternType}:${pattern.description}`;
        
        if (patternMap.has(key)) {
          const existing = patternMap.get(key)!;
          existing.frequency += pattern.frequency;
          existing.significance = Math.max(existing.significance, pattern.significance);
        } else {
          patternMap.set(key, { ...pattern });
        }
      });
    });

    return patternMap;
  }
}

export default MemoryAnalyzer;
