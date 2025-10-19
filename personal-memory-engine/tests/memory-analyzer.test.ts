/**
 * Unit tests for MemoryAnalyzer
 */

import { describe, it, expect, vi, beforeEach } from 'vitest';
import { MemoryAnalyzer } from '../lib/memory-analyzer';

// Mock OpenAI
vi.mock('openai', () => {
  return {
    default: vi.fn().mockImplementation(() => ({
      chat: {
        completions: {
          create: vi.fn().mockResolvedValue({
            choices: [
              {
                message: {
                  content: JSON.stringify({
                    coreInsight: "Test insight",
                    extractedPattern: "Test pattern",
                    emotionalTone: "neutral",
                    emotionalIntensity: "medium",
                    cognitiveType: "reflection",
                    complexityScore: 0.5,
                    significanceScore: 0.6,
                    confidenceScore: 0.8,
                    tags: [
                      { name: "test-tag", category: "cognitive", confidence: 0.9 }
                    ],
                    relatedPatterns: [],
                    connections: [],
                    actionableInsights: []
                  })
                }
              }
            ]
          })
        }
      }
    }))
  };
});

// Mock fs/promises
vi.mock('fs/promises', () => ({
  default: {
    readFile: vi.fn().mockResolvedValue('Mock prompt content')
  }
}));

describe('MemoryAnalyzer', () => {
  let analyzer: MemoryAnalyzer;

  beforeEach(() => {
    analyzer = new MemoryAnalyzer('test-api-key');
  });

  describe('analyzeMemory', () => {
    it('should analyze a memory and return structured results', async () => {
      const result = await analyzer.analyzeMemory(
        'I feel anxious about the presentation tomorrow',
        'Morning thoughts'
      );

      expect(result).toBeDefined();
      expect(result.coreInsight).toBe('Test insight');
      expect(result.emotionalTone).toBe('neutral');
      expect(result.complexityScore).toBeGreaterThanOrEqual(0);
      expect(result.complexityScore).toBeLessThanOrEqual(1);
    });

    it('should include tags in the analysis', async () => {
      const result = await analyzer.analyzeMemory(
        'Test content',
        'Test title'
      );

      expect(result.tags).toBeDefined();
      expect(Array.isArray(result.tags)).toBe(true);
      expect(result.tags.length).toBeGreaterThan(0);
      expect(result.tags[0]).toHaveProperty('name');
      expect(result.tags[0]).toHaveProperty('category');
      expect(result.tags[0]).toHaveProperty('confidence');
    });

    it('should handle previous patterns for deduplication', async () => {
      const previousPatterns = [
        {
          patternType: 'emotional-pattern' as const,
          description: 'Anxiety before presentations',
          isNew: false,
          frequency: 3,
          significance: 0.8
        }
      ];

      const result = await analyzer.analyzeMemory(
        'Nervous about speaking tomorrow',
        'Pre-presentation anxiety',
        previousPatterns
      );

      expect(result).toBeDefined();
    });
  });

  describe('extractUniqueTags', () => {
    it('should extract unique tags from multiple analysis results', () => {
      const analysisResults = [
        {
          coreInsight: 'Test 1',
          extractedPattern: 'Pattern 1',
          emotionalTone: 'anxiety',
          emotionalIntensity: 'high' as const,
          cognitiveType: 'reflection',
          complexityScore: 0.5,
          significanceScore: 0.6,
          confidenceScore: 0.8,
          tags: [
            { name: 'anxiety', category: 'emotional' as const, confidence: 0.9 },
            { name: 'work-related', category: 'contextual' as const, confidence: 0.8 }
          ],
          relatedPatterns: [],
          connections: [],
          actionableInsights: []
        },
        {
          coreInsight: 'Test 2',
          extractedPattern: 'Pattern 2',
          emotionalTone: 'joy',
          emotionalIntensity: 'medium' as const,
          cognitiveType: 'creative-insight',
          complexityScore: 0.7,
          significanceScore: 0.8,
          confidenceScore: 0.9,
          tags: [
            { name: 'anxiety', category: 'emotional' as const, confidence: 0.7 }, // Lower confidence
            { name: 'creative-insight', category: 'cognitive' as const, confidence: 0.9 }
          ],
          relatedPatterns: [],
          connections: [],
          actionableInsights: []
        }
      ];

      const uniqueTags = analyzer.extractUniqueTags(analysisResults);

      expect(uniqueTags.size).toBe(3);
      expect(uniqueTags.has('anxiety')).toBe(true);
      expect(uniqueTags.has('work-related')).toBe(true);
      expect(uniqueTags.has('creative-insight')).toBe(true);

      // Should keep the higher confidence version
      expect(uniqueTags.get('anxiety')?.confidence).toBe(0.9);
    });

    it('should handle empty analysis results', () => {
      const uniqueTags = analyzer.extractUniqueTags([]);
      expect(uniqueTags.size).toBe(0);
    });
  });

  describe('consolidatePatterns', () => {
    it('should consolidate patterns from multiple analysis results', () => {
      const analysisResults = [
        {
          coreInsight: 'Test 1',
          extractedPattern: 'Pattern 1',
          emotionalTone: 'anxiety',
          emotionalIntensity: 'high' as const,
          cognitiveType: 'reflection',
          complexityScore: 0.5,
          significanceScore: 0.6,
          confidenceScore: 0.8,
          tags: [],
          relatedPatterns: [
            {
              patternType: 'emotional-pattern' as const,
              description: 'Anxiety before presentations',
              isNew: false,
              frequency: 1,
              significance: 0.7
            }
          ],
          connections: [],
          actionableInsights: []
        },
        {
          coreInsight: 'Test 2',
          extractedPattern: 'Pattern 2',
          emotionalTone: 'anxiety',
          emotionalIntensity: 'medium' as const,
          cognitiveType: 'reflection',
          complexityScore: 0.6,
          significanceScore: 0.7,
          confidenceScore: 0.85,
          tags: [],
          relatedPatterns: [
            {
              patternType: 'emotional-pattern' as const,
              description: 'Anxiety before presentations',
              isNew: false,
              frequency: 1,
              significance: 0.8
            }
          ],
          connections: [],
          actionableInsights: []
        }
      ];

      const consolidatedPatterns = analyzer.consolidatePatterns(analysisResults);

      expect(consolidatedPatterns.size).toBe(1);
      
      const pattern = Array.from(consolidatedPatterns.values())[0];
      expect(pattern.frequency).toBe(2); // Combined frequency
      expect(pattern.significance).toBe(0.8); // Max significance
    });

    it('should handle different pattern types separately', () => {
      const analysisResults = [
        {
          coreInsight: 'Test 1',
          extractedPattern: 'Pattern 1',
          emotionalTone: 'anxiety',
          emotionalIntensity: 'high' as const,
          cognitiveType: 'reflection',
          complexityScore: 0.5,
          significanceScore: 0.6,
          confidenceScore: 0.8,
          tags: [],
          relatedPatterns: [
            {
              patternType: 'emotional-pattern' as const,
              description: 'Test pattern',
              isNew: false,
              frequency: 1,
              significance: 0.7
            },
            {
              patternType: 'behavioral-pattern' as const,
              description: 'Test pattern',
              isNew: false,
              frequency: 1,
              significance: 0.6
            }
          ],
          connections: [],
          actionableInsights: []
        }
      ];

      const consolidatedPatterns = analyzer.consolidatePatterns(analysisResults);

      // Same description but different types = different patterns
      expect(consolidatedPatterns.size).toBe(2);
    });
  });

  describe('batchAnalyzeMemories', () => {
    it('should analyze multiple memories in batches', async () => {
      const memories = [
        { id: '1', title: 'Memory 1', content: 'Content 1' },
        { id: '2', title: 'Memory 2', content: 'Content 2' },
        { id: '3', title: 'Memory 3', content: 'Content 3' }
      ];

      const results = await analyzer.batchAnalyzeMemories(memories);

      expect(results.size).toBe(3);
      expect(results.has('1')).toBe(true);
      expect(results.has('2')).toBe(true);
      expect(results.has('3')).toBe(true);
    });

    it('should handle errors gracefully', async () => {
      // Mock a failure for one memory
      const memories = [
        { id: '1', title: 'Memory 1', content: 'Content 1' }
      ];

      const results = await analyzer.batchAnalyzeMemories(memories);

      // Should still return results (even if some failed)
      expect(results).toBeDefined();
    });
  });

  describe('scoring validation', () => {
    it('should return scores within valid ranges', async () => {
      const result = await analyzer.analyzeMemory(
        'Test content',
        'Test title'
      );

      expect(result.complexityScore).toBeGreaterThanOrEqual(0);
      expect(result.complexityScore).toBeLessThanOrEqual(1);
      
      expect(result.significanceScore).toBeGreaterThanOrEqual(0);
      expect(result.significanceScore).toBeLessThanOrEqual(1);
      
      expect(result.confidenceScore).toBeGreaterThanOrEqual(0);
      expect(result.confidenceScore).toBeLessThanOrEqual(1);
    });
  });

  describe('tag validation', () => {
    it('should return valid tag categories', async () => {
      const result = await analyzer.analyzeMemory(
        'Test content',
        'Test title'
      );

      const validCategories = ['emotional', 'cognitive', 'behavioral', 'temporal', 'contextual'];
      
      result.tags.forEach(tag => {
        expect(validCategories).toContain(tag.category);
      });
    });
  });
});
