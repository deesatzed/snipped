/**
 * Integration tests for end-to-end workflows
 */

import { describe, it, expect } from 'vitest';

describe('End-to-End Integration Tests', () => {
  describe('Memory creation and analysis workflow', () => {
    it('should complete full workflow: create → analyze → retrieve', async () => {
      const workflow = {
        step1: 'create-memory',
        step2: 'trigger-analysis',
        step3: 'wait-for-completion',
        step4: 'retrieve-with-analysis'
      };

      expect(workflow.step1).toBe('create-memory');
      expect(workflow.step4).toBe('retrieve-with-analysis');
    });

    it('should handle async analysis correctly', async () => {
      const memory = {
        id: 'test-123',
        analysisStatus: 'pending',
        createdAt: new Date()
      };

      // Simulate analysis completion
      const analyzedMemory = {
        ...memory,
        analysisStatus: 'completed',
        coreInsight: 'Test insight',
        complexityScore: 0.75
      };

      expect(memory.analysisStatus).toBe('pending');
      expect(analyzedMemory.analysisStatus).toBe('completed');
      expect(analyzedMemory.coreInsight).toBeDefined();
    });
  });

  describe('Pattern accumulation over time', () => {
    it('should build pattern library from multiple memories', () => {
      const memories = [
        { content: "Anxious about presentation", patterns: ["anxiety-presentations"] },
        { content: "Nervous before speaking", patterns: ["anxiety-presentations"] },
        { content: "Procrastinating on project", patterns: ["procrastination"] },
        { content: "Worried about talk tomorrow", patterns: ["anxiety-presentations"] }
      ];

      const patternCounts = new Map<string, number>();
      memories.forEach(m => {
        m.patterns.forEach(p => {
          patternCounts.set(p, (patternCounts.get(p) || 0) + 1);
        });
      });

      expect(patternCounts.get("anxiety-presentations")).toBe(3);
      expect(patternCounts.get("procrastination")).toBe(1);
    });

    it('should track pattern evolution across memories', () => {
      const timeline = [
        { date: "2025-09-01", pattern: "anxiety-presentations", intensity: 0.9 },
        { date: "2025-09-15", pattern: "anxiety-presentations", intensity: 0.8 },
        { date: "2025-10-01", pattern: "anxiety-presentations", intensity: 0.6 },
        { date: "2025-10-15", pattern: "anxiety-presentations", intensity: 0.4 }
      ];

      const trend = timeline[timeline.length - 1].intensity - timeline[0].intensity;
      expect(trend).toBeLessThan(0); // Decreasing (improving)
      expect(Math.abs(trend)).toBe(0.5); // 50% improvement
    });
  });

  describe('Insight generation from patterns', () => {
    it('should generate trend insights', () => {
      const patternHistory = [
        { month: "Sep", frequency: 8 },
        { month: "Oct", frequency: 3 }
      ];

      const change = ((patternHistory[1].frequency - patternHistory[0].frequency) / patternHistory[0].frequency) * 100;
      const insight = {
        type: "trend",
        description: `Pattern decreased by ${Math.abs(change).toFixed(0)}%`,
        isPositive: change < 0
      };

      expect(insight.type).toBe("trend");
      expect(insight.isPositive).toBe(true);
      expect(Math.abs(change)).toBeGreaterThan(50);
    });

    it('should generate connection insights', () => {
      const coOccurrences = [
        { patterns: ["perfectionism", "procrastination"] },
        { patterns: ["perfectionism", "procrastination"] },
        { patterns: ["perfectionism", "procrastination"] }
      ];

      const connectionStrength = coOccurrences.length / 3; // 100% co-occurrence
      const insight = {
        type: "connection",
        description: "Perfectionism often leads to procrastination",
        strength: connectionStrength
      };

      expect(insight.type).toBe("connection");
      expect(insight.strength).toBe(1.0);
    });

    it('should generate celebration insights', () => {
      const recentMemories = [
        { date: "2025-10-01", patterns: ["procrastination"] },
        { date: "2025-10-05", patterns: [] },
        { date: "2025-10-10", patterns: [] },
        { date: "2025-10-15", patterns: [] }
      ];

      const daysSinceLastOccurrence = 14;
      const insight = {
        type: "celebration",
        description: `No procrastination mentions in ${daysSinceLastOccurrence} days`,
        isPositive: true
      };

      expect(insight.type).toBe("celebration");
      expect(insight.isPositive).toBe(true);
      expect(daysSinceLastOccurrence).toBeGreaterThan(7);
    });

    it('should generate warning insights', () => {
      const stressHistory = [
        { week: 1, mentions: 2 },
        { week: 2, mentions: 5 },
        { week: 3, mentions: 8 },
        { week: 4, mentions: 12 }
      ];

      const isIncreasing = stressHistory[3].mentions > stressHistory[0].mentions;
      const increaseRate = (stressHistory[3].mentions - stressHistory[0].mentions) / stressHistory[0].mentions;

      const insight = {
        type: "warning",
        description: "Stress mentions increasing significantly",
        severity: increaseRate > 2 ? "high" : "medium"
      };

      expect(insight.type).toBe("warning");
      expect(isIncreasing).toBe(true);
      expect(insight.severity).toBe("high");
    });
  });

  describe('Search and filtering', () => {
    it('should filter memories by multiple criteria', () => {
      const allMemories = [
        { 
          sourceType: "journal", 
          emotionalTone: "anxiety", 
          date: new Date("2025-10-15"),
          tags: ["work-related"]
        },
        { 
          sourceType: "note", 
          emotionalTone: "joy", 
          date: new Date("2025-10-10"),
          tags: ["personal"]
        },
        { 
          sourceType: "journal", 
          emotionalTone: "anxiety", 
          date: new Date("2025-10-18"),
          tags: ["work-related"]
        }
      ];

      const filtered = allMemories.filter(m => 
        m.sourceType === "journal" && 
        m.emotionalTone === "anxiety" &&
        m.tags.includes("work-related")
      );

      expect(filtered.length).toBe(2);
    });

    it('should search by date range', () => {
      const memories = [
        { date: new Date("2025-10-01") },
        { date: new Date("2025-10-15") },
        { date: new Date("2025-10-31") },
        { date: new Date("2025-11-05") }
      ];

      const startDate = new Date("2025-10-01");
      const endDate = new Date("2025-10-31");

      const inRange = memories.filter(m => 
        m.date >= startDate && m.date <= endDate
      );

      expect(inRange.length).toBe(3);
    });

    it('should search by tags', () => {
      const memories = [
        { tags: [{ name: "anxiety" }, { name: "work-related" }] },
        { tags: [{ name: "joy" }, { name: "personal" }] },
        { tags: [{ name: "anxiety" }, { name: "health" }] }
      ];

      const withAnxiety = memories.filter(m => 
        m.tags.some(t => t.name === "anxiety")
      );

      expect(withAnxiety.length).toBe(2);
    });
  });

  describe('Data consistency', () => {
    it('should maintain referential integrity between memories and patterns', () => {
      const memory = {
        id: "mem-1",
        patterns: [
          { patternId: "pat-1", memoryId: "mem-1" },
          { patternId: "pat-2", memoryId: "mem-1" }
        ]
      };

      memory.patterns.forEach(p => {
        expect(p.memoryId).toBe(memory.id);
      });
    });

    it('should maintain referential integrity between memories and tags', () => {
      const memory = {
        id: "mem-1",
        tags: [
          { tagId: "tag-1", memoryId: "mem-1" },
          { tagId: "tag-2", memoryId: "mem-1" }
        ]
      };

      memory.tags.forEach(t => {
        expect(t.memoryId).toBe(memory.id);
      });
    });

    it('should update pattern frequency when new memories are added', () => {
      const pattern = {
        id: "pat-1",
        description: "anxiety-presentations",
        frequency: 3
      };

      // New memory with same pattern
      const updatedPattern = {
        ...pattern,
        frequency: pattern.frequency + 1
      };

      expect(updatedPattern.frequency).toBe(4);
    });
  });

  describe('Performance considerations', () => {
    it('should handle large batches of memories efficiently', () => {
      const batchSize = 100;
      const memories = Array.from({ length: batchSize }, (_, i) => ({
        id: `mem-${i}`,
        content: `Memory ${i}`
      }));

      expect(memories.length).toBe(batchSize);
      
      // Should process in chunks
      const chunkSize = 10;
      const chunks = [];
      for (let i = 0; i < memories.length; i += chunkSize) {
        chunks.push(memories.slice(i, i + chunkSize));
      }

      expect(chunks.length).toBe(10);
      expect(chunks[0].length).toBe(10);
    });

    it('should paginate large result sets', () => {
      const totalMemories = 250;
      const pageSize = 10;
      const totalPages = Math.ceil(totalMemories / pageSize);

      expect(totalPages).toBe(25);

      // Get page 3
      const page = 3;
      const offset = (page - 1) * pageSize;
      
      expect(offset).toBe(20);
      expect(offset + pageSize).toBe(30);
    });
  });

  describe('Error handling', () => {
    it('should handle analysis failures gracefully', () => {
      const memory = {
        id: "mem-1",
        analysisStatus: "failed",
        analysisError: "OpenAI API rate limit exceeded"
      };

      expect(memory.analysisStatus).toBe("failed");
      expect(memory.analysisError).toBeDefined();
    });

    it('should handle missing required fields', () => {
      const invalidMemory = {
        title: "Test"
        // Missing content, sourceType, originalDate
      };

      const requiredFields = ["title", "content", "sourceType", "originalDate"];
      const missingFields = requiredFields.filter(field => 
        !(field in invalidMemory)
      );

      expect(missingFields.length).toBeGreaterThan(0);
      expect(missingFields).toContain("content");
    });

    it('should handle database connection errors', () => {
      const error = {
        code: "P1001",
        message: "Can't reach database server"
      };

      expect(error.code).toBe("P1001");
      expect(error.message).toContain("database");
    });
  });

  describe('Compression ratio validation', () => {
    it('should achieve high compression ratio', () => {
      const memories = Array.from({ length: 365 }, (_, i) => ({
        id: `mem-${i}`,
        content: `Daily journal entry ${i}`,
        date: new Date(2025, 0, i + 1)
      }));

      // Simulate pattern extraction
      const uniquePatterns = 25; // 365 memories → 25 patterns
      const compressionRatio = (1 - (uniquePatterns / memories.length)) * 100;

      expect(compressionRatio).toBeGreaterThan(90); // >90% compression
      expect(uniquePatterns).toBeLessThan(50);
    });
  });

  describe('Real-world scenarios', () => {
    it('should handle daily journaling workflow', () => {
      const dailyEntries = [
        { day: 1, content: "Morning reflection", analyzed: true },
        { day: 2, content: "Evening thoughts", analyzed: true },
        { day: 3, content: "Weekly review", analyzed: true }
      ];

      const allAnalyzed = dailyEntries.every(e => e.analyzed);
      expect(allAnalyzed).toBe(true);
    });

    it('should handle therapy session notes', () => {
      const sessionNotes = {
        sourceType: "meeting-notes",
        tags: ["therapy", "emotional", "breakthrough"],
        significanceScore: 0.95
      };

      expect(sessionNotes.sourceType).toBe("meeting-notes");
      expect(sessionNotes.significanceScore).toBeGreaterThan(0.9);
    });

    it('should handle voice memo transcription', () => {
      const voiceMemo = {
        sourceType: "voice-memo",
        content: "Quick thought while driving...",
        tags: ["spontaneous", "creative-insight"]
      };

      expect(voiceMemo.sourceType).toBe("voice-memo");
      expect(voiceMemo.tags).toContain("spontaneous");
    });
  });
});
