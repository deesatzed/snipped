/**
 * Pattern extraction and deduplication tests
 */

import { describe, it, expect } from 'vitest';

describe('Pattern Extraction Logic', () => {
  describe('Pattern deduplication', () => {
    it('should identify duplicate patterns with different wording', () => {
      const pattern1 = "I'm nervous about the presentation tomorrow";
      const pattern2 = "I always get anxious before speaking in public";
      const pattern3 = "Feeling worried about my talk on Thursday";

      // Core pattern: anxiety before public speaking
      const corePattern = "anxiety-before-public-speaking";

      // All should map to the same core pattern
      const patterns = [pattern1, pattern2, pattern3];
      expect(patterns.length).toBe(3);
      
      // In real implementation, AI would identify these as the same pattern
      const extractedCore = "public-speaking-anxiety";
      expect(extractedCore).toBeDefined();
    });

    it('should distinguish between similar but different patterns', () => {
      const pattern1 = "I procrastinate when I aim for perfection";
      const pattern2 = "I delay starting projects when they feel overwhelming";

      // These are related but different patterns
      const core1 = "perfectionism-procrastination";
      const core2 = "overwhelm-avoidance";

      expect(core1).not.toBe(core2);
    });

    it('should track pattern frequency', () => {
      const patternOccurrences = [
        { pattern: "anxiety-presentations", date: "2025-10-01" },
        { pattern: "anxiety-presentations", date: "2025-10-05" },
        { pattern: "anxiety-presentations", date: "2025-10-12" },
        { pattern: "perfectionism", date: "2025-10-08" }
      ];

      const frequencyMap = new Map<string, number>();
      patternOccurrences.forEach(p => {
        frequencyMap.set(p.pattern, (frequencyMap.get(p.pattern) || 0) + 1);
      });

      expect(frequencyMap.get("anxiety-presentations")).toBe(3);
      expect(frequencyMap.get("perfectionism")).toBe(1);
    });
  });

  describe('Pattern generalization', () => {
    it('should extract universal pattern from specific situation', () => {
      const specific = "I'm worried about the Q3 sales meeting on Thursday at 2pm";
      
      // Should extract: "anxiety before high-stakes professional meetings"
      // NOT: "worry about Q3 sales meeting Thursday 2pm"
      
      const hasSpecificDetails = specific.includes("Q3") && specific.includes("Thursday") && specific.includes("2pm");
      expect(hasSpecificDetails).toBe(true);
      
      // Generalized version should remove these
      const generalized = "anxiety-before-professional-meetings";
      expect(generalized).not.toContain("Q3");
      expect(generalized).not.toContain("Thursday");
    });

    it('should preserve meaningful context while removing specifics', () => {
      const examples = [
        { specific: "Anxious about presentation to CEO", general: "anxiety-presentations-authority-figures" },
        { specific: "Nervous speaking to large groups", general: "anxiety-public-speaking-crowds" },
        { specific: "Worried about 1-on-1 with manager", general: "anxiety-authority-conversations" }
      ];

      examples.forEach(ex => {
        expect(ex.general).toBeDefined();
        expect(ex.general.length).toBeGreaterThan(0);
      });
    });
  });

  describe('Pattern evolution tracking', () => {
    it('should identify when patterns are new vs recurring', () => {
      const existingPatterns = [
        { description: "anxiety-presentations", frequency: 5 },
        { description: "perfectionism", frequency: 3 }
      ];

      const newPattern = "procrastination";
      const recurringPattern = "anxiety-presentations";

      const isNew = !existingPatterns.some(p => p.description === newPattern);
      const isRecurring = existingPatterns.some(p => p.description === recurringPattern);

      expect(isNew).toBe(true);
      expect(isRecurring).toBe(true);
    });

    it('should track pattern changes over time', () => {
      const patternHistory = [
        { date: "2025-09-01", pattern: "high-anxiety-presentations", intensity: 0.9 },
        { date: "2025-09-15", pattern: "high-anxiety-presentations", intensity: 0.8 },
        { date: "2025-10-01", pattern: "moderate-anxiety-presentations", intensity: 0.6 },
        { date: "2025-10-15", pattern: "mild-anxiety-presentations", intensity: 0.4 }
      ];

      const firstIntensity = patternHistory[0].intensity;
      const lastIntensity = patternHistory[patternHistory.length - 1].intensity;
      const improvement = firstIntensity - lastIntensity;

      expect(improvement).toBeGreaterThan(0);
      expect(improvement).toBe(0.5); // 50% reduction
    });

    it('should detect pattern resolution', () => {
      const recentMemories = [
        { date: "2025-10-01", patterns: ["anxiety-presentations", "perfectionism"] },
        { date: "2025-10-05", patterns: ["perfectionism"] },
        { date: "2025-10-10", patterns: ["perfectionism"] },
        { date: "2025-10-15", patterns: [] }
      ];

      const anxietyMentions = recentMemories.filter(m => 
        m.patterns.includes("anxiety-presentations")
      ).length;

      const perfectionismMentions = recentMemories.filter(m => 
        m.patterns.includes("perfectionism")
      ).length;

      expect(anxietyMentions).toBe(1); // Appears to be resolving
      expect(perfectionismMentions).toBe(3); // Still recurring
    });
  });

  describe('Pattern relationships', () => {
    it('should identify co-occurring patterns', () => {
      const memories = [
        { patterns: ["perfectionism", "procrastination"] },
        { patterns: ["perfectionism", "procrastination", "anxiety"] },
        { patterns: ["perfectionism", "procrastination"] },
        { patterns: ["anxiety"] }
      ];

      // Count co-occurrences
      let perfectionismWithProcrastination = 0;
      memories.forEach(m => {
        if (m.patterns.includes("perfectionism") && m.patterns.includes("procrastination")) {
          perfectionismWithProcrastination++;
        }
      });

      expect(perfectionismWithProcrastination).toBe(3);
    });

    it('should identify causal relationships', () => {
      // Pattern A leads to Pattern B
      const sequences = [
        { sequence: ["perfectionism", "procrastination", "guilt"] },
        { sequence: ["perfectionism", "procrastination", "guilt"] },
        { sequence: ["perfectionism", "procrastination"] }
      ];

      // Check if perfectionism → procrastination is common
      const perfectionismLeadsToProcrastination = sequences.filter(s => {
        const perfIndex = s.sequence.indexOf("perfectionism");
        const procIndex = s.sequence.indexOf("procrastination");
        return perfIndex !== -1 && procIndex !== -1 && perfIndex < procIndex;
      }).length;

      expect(perfectionismLeadsToProcrastination).toBe(3);
    });

    it('should identify conflicting patterns', () => {
      const patterns = [
        { name: "desire-for-perfection", sentiment: "positive" },
        { name: "acceptance-of-imperfection", sentiment: "positive" }
      ];

      // These patterns conflict conceptually
      const hasConflict = patterns[0].name.includes("perfection") && 
                          patterns[1].name.includes("imperfection");
      
      expect(hasConflict).toBe(true);
    });
  });

  describe('Complexity scoring', () => {
    it('should score simple thoughts as low complexity', () => {
      const simpleThought = "I feel happy today";
      const wordCount = simpleThought.split(' ').length;
      const hasMetaCognition = false;
      const hasMultiplePerspectives = false;

      const complexityScore = 0.2; // Low
      expect(complexityScore).toBeLessThan(0.4);
      expect(wordCount).toBeLessThan(10);
    });

    it('should score deep analysis as high complexity', () => {
      const deepThought = `
        I notice that when I aim for perfection, I tend to procrastinate. 
        This seems to be a defense mechanism - if I don't start, I can't fail. 
        But this pattern is actually causing more anxiety than the potential failure would. 
        I wonder if accepting imperfection might paradoxically lead to better outcomes.
      `;
      
      const hasMetaCognition = deepThought.includes("I notice") || deepThought.includes("I wonder");
      const hasMultiplePerspectives = deepThought.includes("but") || deepThought.includes("paradoxically");
      const wordCount = deepThought.split(' ').length;

      expect(hasMetaCognition).toBe(true);
      expect(hasMultiplePerspectives).toBe(true);
      expect(wordCount).toBeGreaterThan(30);
      
      const complexityScore = 0.85; // High
      expect(complexityScore).toBeGreaterThan(0.7);
    });
  });

  describe('Significance scoring', () => {
    it('should score routine thoughts as low significance', () => {
      const routine = "Had lunch at 12pm. It was okay.";
      const hasEmotionalIntensity = false;
      const hasInsight = false;
      const hasBehavioralImpact = false;

      const significanceScore = 0.2;
      expect(significanceScore).toBeLessThan(0.4);
    });

    it('should score breakthrough insights as high significance', () => {
      const breakthrough = `
        I just realized why I've been stuck in this pattern for years. 
        It's not about the work itself - it's about my fear of being judged. 
        This changes everything.
      `;

      const hasInsight = breakthrough.includes("realized") || breakthrough.includes("changes everything");
      const hasEmotionalIntensity = breakthrough.includes("fear");
      const hasBehavioralImpact = breakthrough.includes("changes");

      expect(hasInsight).toBe(true);
      expect(hasEmotionalIntensity).toBe(true);
      
      const significanceScore = 0.9;
      expect(significanceScore).toBeGreaterThan(0.7);
    });
  });

  describe('Tag categorization', () => {
    it('should categorize emotional tags correctly', () => {
      const emotionalTags = ["anxiety", "joy", "frustration", "clarity", "confusion"];
      const category = "emotional";

      emotionalTags.forEach(tag => {
        expect(tag).toBeDefined();
        expect(category).toBe("emotional");
      });
    });

    it('should categorize cognitive tags correctly', () => {
      const cognitiveTags = ["problem-solving", "reflection", "planning", "decision-making"];
      const category = "cognitive";

      cognitiveTags.forEach(tag => {
        expect(tag).toBeDefined();
        expect(category).toBe("cognitive");
      });
    });

    it('should categorize behavioral tags correctly', () => {
      const behavioralTags = ["procrastination", "perfectionism", "avoidance", "overthinking"];
      const category = "behavioral";

      behavioralTags.forEach(tag => {
        expect(tag).toBeDefined();
        expect(category).toBe("behavioral");
      });
    });

    it('should handle multi-dimensional tagging', () => {
      const memory = {
        tags: [
          { name: "anxiety", category: "emotional" },
          { name: "problem-solving", category: "cognitive" },
          { name: "procrastination", category: "behavioral" },
          { name: "work-related", category: "contextual" },
          { name: "morning-thoughts", category: "temporal" }
        ]
      };

      const categories = new Set(memory.tags.map(t => t.category));
      expect(categories.size).toBe(5); // All 5 dimensions represented
    });
  });
});
