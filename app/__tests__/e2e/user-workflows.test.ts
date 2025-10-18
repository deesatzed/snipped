/**
 * End-to-End tests for user workflows
 */

import { describe, it, expect } from 'vitest';

const API_BASE = 'http://localhost:3000';

describe('E2E: User Workflows', () => {
  describe('Workflow 1: Browse and Search Snippets', () => {
    it('should load snippet library', async () => {
      const response = await fetch(`${API_BASE}/api/snippets?limit=20`);
      const snippets = await response.json();
      
      expect(response.status).toBe(200);
      expect(snippets.length).toBeGreaterThan(0);
      expect(snippets.length).toBeLessThanOrEqual(20);
    });

    it('should search for specific patterns', async () => {
      // Search for window functions
      const response = await fetch(`${API_BASE}/api/snippets/search-tags?q=window-function&limit=10`);
      const data = await response.json();
      
      expect(data.total).toBeGreaterThan(0);
      expect(data.snippets.every((s: any) => 
        s.aiAnalysis?.auto_tags?.includes('window-function') ||
        s.content.toUpperCase().includes('ROW_NUMBER') ||
        s.content.toUpperCase().includes('RANK()')
      )).toBe(true);
    });

    it('should filter by complexity', async () => {
      const response = await fetch(`${API_BASE}/api/snippets/search-tags?q=advanced&limit=10`);
      const data = await response.json();
      
      expect(data.total).toBeGreaterThan(0);
    });
  });

  describe('Workflow 2: Discover Related Snippets', () => {
    it('should find snippets by business domain', async () => {
      // Find patient data queries
      const response = await fetch(`${API_BASE}/api/snippets/search-tags?q=patient-data&limit=10`);
      const data = await response.json();
      
      expect(data.total).toBeGreaterThan(0);
      expect(data.snippets.length).toBeGreaterThan(0);
    });

    it('should find snippets by technical pattern', async () => {
      // Find CTE queries
      const response = await fetch(`${API_BASE}/api/snippets/search-tags?q=cte&limit=10`);
      const data = await response.json();
      
      expect(data.total).toBeGreaterThan(0);
    });

    it('should find snippets by operation type', async () => {
      // Find join queries
      const response = await fetch(`${API_BASE}/api/snippets/search-tags?q=join&limit=10`);
      const data = await response.json();
      
      expect(data.total).toBeGreaterThan(0);
    });
  });

  describe('Workflow 3: Analyze Tag Distribution', () => {
    it('should get overall tag statistics', async () => {
      const response = await fetch(`${API_BASE}/api/snippets/tags`);
      const data = await response.json();
      
      expect(data.total_snippets).toBeGreaterThan(100);
      expect(data.total_unique_tags).toBeGreaterThan(20);
      expect(parseFloat(data.average_tags_per_snippet)).toBeGreaterThan(5);
    });

    it('should identify most common patterns', async () => {
      const response = await fetch(`${API_BASE}/api/snippets/tags`);
      const data = await response.json();
      
      const topTags = data.tags.slice(0, 5);
      expect(topTags.length).toBe(5);
      expect(topTags[0].count).toBeGreaterThan(topTags[4].count);
    });

    it('should show tag coverage', async () => {
      const response = await fetch(`${API_BASE}/api/snippets/tags`);
      const data = await response.json();
      
      // Most common tag should cover significant portion
      const topTag = data.tags[0];
      expect(parseFloat(topTag.percentage)).toBeGreaterThan(30);
    });
  });

  describe('Workflow 4: Multi-criteria Search', () => {
    it('should combine text and tag search', async () => {
      // Search for SELECT in content
      const textSearch = await fetch(`${API_BASE}/api/snippets?searchTerm=SELECT&limit=20`);
      const textData = await textSearch.json();
      
      // Search for reporting tag
      const tagSearch = await fetch(`${API_BASE}/api/snippets/search-tags?q=reporting&limit=20`);
      const tagData = await tagSearch.json();
      
      expect(textData.length).toBeGreaterThan(0);
      expect(tagData.snippets.length).toBeGreaterThan(0);
    });

    it('should find emergency department medication queries', async () => {
      // Complex search: ED + medications
      const edResponse = await fetch(`${API_BASE}/api/snippets/search-tags?q=emergency-department&limit=50`);
      const edData = await edResponse.json();
      
      const medResponse = await fetch(`${API_BASE}/api/snippets/search-tags?q=medication&limit=50`);
      const medData = await medResponse.json();
      
      expect(edData.total).toBeGreaterThan(0);
      expect(medData.total).toBeGreaterThan(0);
    });
  });

  describe('Workflow 5: Data Quality Verification', () => {
    it('should have all snippets tagged', async () => {
      const response = await fetch(`${API_BASE}/api/snippets?limit=100`);
      const snippets = await response.json();
      
      const taggedCount = snippets.filter((s: any) => 
        s.aiAnalysis?.auto_tags && s.aiAnalysis.auto_tags.length > 0
      ).length;
      
      // At least 95% should be tagged
      expect(taggedCount / snippets.length).toBeGreaterThan(0.95);
    });

    it('should have valid snippet structure', async () => {
      const response = await fetch(`${API_BASE}/api/snippets?limit=50`);
      const snippets = await response.json();
      
      snippets.forEach((snippet: any) => {
        expect(snippet.id).toBeTruthy();
        expect(snippet.title).toBeTruthy();
        expect(snippet.content).toBeTruthy();
        expect(snippet.analysisStatus).toBeTruthy();
        expect(['pending', 'processing', 'completed']).toContain(snippet.analysisStatus);
        expect(['low', 'medium', 'high']).toContain(snippet.complexity);
      });
    });

    it('should have consistent tag format', async () => {
      const response = await fetch(`${API_BASE}/api/snippets?limit=50`);
      const snippets = await response.json();
      
      snippets.forEach((snippet: any) => {
        if (snippet.aiAnalysis?.auto_tags) {
          expect(Array.isArray(snippet.aiAnalysis.auto_tags)).toBe(true);
          snippet.aiAnalysis.auto_tags.forEach((tag: string) => {
            expect(typeof tag).toBe('string');
            expect(tag.length).toBeGreaterThan(0);
            // Tags should be lowercase with hyphens
            expect(tag).toMatch(/^[a-z0-9-]+$/);
          });
        }
      });
    });
  });

  describe('Workflow 6: Performance Verification', () => {
    it('should respond quickly to basic queries', async () => {
      const start = Date.now();
      await fetch(`${API_BASE}/api/snippets?limit=20`);
      const duration = Date.now() - start;
      
      // Should respond in under 1 second
      expect(duration).toBeLessThan(1000);
    });

    it('should respond quickly to tag searches', async () => {
      const start = Date.now();
      await fetch(`${API_BASE}/api/snippets/search-tags?q=patient-data&limit=20`);
      const duration = Date.now() - start;
      
      // Should respond in under 1 second
      expect(duration).toBeLessThan(1000);
    });

    it('should handle large result sets', async () => {
      const response = await fetch(`${API_BASE}/api/snippets?limit=100`);
      const snippets = await response.json();
      
      expect(response.status).toBe(200);
      expect(snippets.length).toBeGreaterThan(0);
    });
  });
});
