/**
 * Unit tests for /api/snippets endpoint
 */

import { describe, it, expect, beforeAll, afterAll } from 'vitest';

const API_BASE = 'http://localhost:3000';

describe('Snippets API', () => {
  describe('GET /api/snippets', () => {
    it('should return snippets array', async () => {
      const response = await fetch(`${API_BASE}/api/snippets?limit=5`);
      const data = await response.json();
      
      expect(response.status).toBe(200);
      expect(Array.isArray(data)).toBe(true);
      expect(data.length).toBeGreaterThan(0);
      expect(data.length).toBeLessThanOrEqual(5);
    });

    it('should return snippets with correct structure', async () => {
      const response = await fetch(`${API_BASE}/api/snippets?limit=1`);
      const data = await response.json();
      
      const snippet = data[0];
      expect(snippet).toHaveProperty('id');
      expect(snippet).toHaveProperty('title');
      expect(snippet).toHaveProperty('content');
      expect(snippet).toHaveProperty('analysisStatus');
      expect(snippet).toHaveProperty('complexity');
    });

    it('should respect limit parameter', async () => {
      const response = await fetch(`${API_BASE}/api/snippets?limit=10`);
      const data = await response.json();
      
      expect(data.length).toBeLessThanOrEqual(10);
    });

    it('should cap limit at 100', async () => {
      const response = await fetch(`${API_BASE}/api/snippets?limit=500`);
      const data = await response.json();
      
      expect(data.length).toBeLessThanOrEqual(100);
    });

    it('should support search by term', async () => {
      const response = await fetch(`${API_BASE}/api/snippets?searchTerm=SELECT&limit=5`);
      const data = await response.json();
      
      expect(response.status).toBe(200);
      expect(Array.isArray(data)).toBe(true);
    });

    it('should include AI analysis with tags', async () => {
      const response = await fetch(`${API_BASE}/api/snippets?limit=5`);
      const data = await response.json();
      
      const taggedSnippets = data.filter((s: any) => s.aiAnalysis?.auto_tags);
      expect(taggedSnippets.length).toBeGreaterThan(0);
    });
  });

  describe('GET /api/snippets/search-tags', () => {
    it('should search by tags', async () => {
      const response = await fetch(`${API_BASE}/api/snippets/search-tags?q=window-function&limit=5`);
      const data = await response.json();
      
      expect(response.status).toBe(200);
      expect(data).toHaveProperty('query');
      expect(data).toHaveProperty('total');
      expect(data).toHaveProperty('snippets');
      expect(Array.isArray(data.snippets)).toBe(true);
    });

    it('should require query parameter', async () => {
      const response = await fetch(`${API_BASE}/api/snippets/search-tags`);
      
      expect(response.status).toBe(400);
    });

    it('should find snippets by technical tags', async () => {
      const response = await fetch(`${API_BASE}/api/snippets/search-tags?q=cte&limit=10`);
      const data = await response.json();
      
      expect(data.total).toBeGreaterThan(0);
      expect(data.snippets.length).toBeGreaterThan(0);
    });

    it('should find snippets by business domain tags', async () => {
      const response = await fetch(`${API_BASE}/api/snippets/search-tags?q=patient-data&limit=10`);
      const data = await response.json();
      
      expect(data.total).toBeGreaterThan(0);
    });
  });

  describe('GET /api/snippets/tags', () => {
    it('should return tag statistics', async () => {
      const response = await fetch(`${API_BASE}/api/snippets/tags`);
      const data = await response.json();
      
      expect(response.status).toBe(200);
      expect(data).toHaveProperty('total_snippets');
      expect(data).toHaveProperty('total_unique_tags');
      expect(data).toHaveProperty('average_tags_per_snippet');
      expect(data).toHaveProperty('tags');
      expect(Array.isArray(data.tags)).toBe(true);
    });

    it('should return tags sorted by frequency', async () => {
      const response = await fetch(`${API_BASE}/api/snippets/tags`);
      const data = await response.json();
      
      const tags = data.tags;
      expect(tags.length).toBeGreaterThan(0);
      
      // Check descending order
      for (let i = 0; i < tags.length - 1; i++) {
        expect(tags[i].count).toBeGreaterThanOrEqual(tags[i + 1].count);
      }
    });

    it('should include tag metadata', async () => {
      const response = await fetch(`${API_BASE}/api/snippets/tags`);
      const data = await response.json();
      
      const tag = data.tags[0];
      expect(tag).toHaveProperty('tag');
      expect(tag).toHaveProperty('count');
      expect(tag).toHaveProperty('percentage');
    });

    it('should have expected tag count', async () => {
      const response = await fetch(`${API_BASE}/api/snippets/tags`);
      const data = await response.json();
      
      expect(data.total_unique_tags).toBeGreaterThan(20);
      expect(data.total_snippets).toBeGreaterThan(100);
    });
  });
});
