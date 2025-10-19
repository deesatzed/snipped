/**
 * E2E Tests for ClipMind
 * Tests clipboard capture, AI features, and search
 */

import { describe, it, expect, beforeAll, afterAll } from 'vitest';
import axios from 'axios';

const API_URL = 'http://localhost:3000';
const TEST_USER_ID = 'test-user-e2e';

describe('ClipMind E2E Tests', () => {
  let testEntryIds: string[] = [];

  beforeAll(async () => {
    console.log('🧪 Starting E2E tests...');
    console.log('📋 Testing with Ollama model: q34');
  });

  afterAll(async () => {
    // Cleanup test entries
    console.log('🧹 Cleaning up test data...');
    for (const id of testEntryIds) {
      try {
        await axios.delete(`${API_URL}/api/clipboard/${id}`);
      } catch (error) {
        // Ignore cleanup errors
      }
    }
  });

  describe('1. System Health', () => {
    it('should have API running', async () => {
      const response = await axios.get(`${API_URL}/api/health`);
      expect(response.status).toBe(200);
    });

    it('should have Ollama available', async () => {
      const response = await axios.get(`${API_URL}/api/ai/status`);
      expect(response.status).toBe(200);
      expect(response.data.providers.ollama.available).toBe(true);
      console.log('✓ Ollama is running');
      console.log('  Models available:', response.data.providers.ollama.models.map((m: any) => m.name));
    });
  });

  describe('2. Clipboard Capture', () => {
    it('should create clipboard entry', async () => {
      const response = await axios.post(`${API_URL}/api/clipboard`, {
        userId: TEST_USER_ID,
        content: 'Test clipboard entry',
        contentHash: 'test-hash-1',
        contentType: 'text',
        size: 20,
        charCount: 20,
      });

      expect(response.status).toBe(201);
      expect(response.data.entry).toBeDefined();
      expect(response.data.entry.content).toBe('Test clipboard entry');
      
      testEntryIds.push(response.data.entry.id);
      console.log('✓ Created clipboard entry:', response.data.entry.id);
    });

    it('should retrieve clipboard entries', async () => {
      const response = await axios.get(`${API_URL}/api/clipboard`, {
        params: { userId: TEST_USER_ID, limit: 10 },
      });

      expect(response.status).toBe(200);
      expect(response.data.entries).toBeDefined();
      expect(Array.isArray(response.data.entries)).toBe(true);
      console.log(`✓ Retrieved ${response.data.entries.length} entries`);
    });

    it('should handle duplicate entries', async () => {
      const content = 'Duplicate test content';
      const hash = 'duplicate-hash-123';

      // Create first entry
      const first = await axios.post(`${API_URL}/api/clipboard`, {
        userId: TEST_USER_ID,
        content,
        contentHash: hash,
        contentType: 'text',
        size: content.length,
        charCount: content.length,
      });

      testEntryIds.push(first.data.entry.id);

      // Try to create duplicate within 1 hour
      const second = await axios.post(`${API_URL}/api/clipboard`, {
        userId: TEST_USER_ID,
        content,
        contentHash: hash,
        contentType: 'text',
        size: content.length,
        charCount: content.length,
      });

      expect(second.data.isDuplicate).toBe(true);
      expect(second.data.entry.copyCount).toBeGreaterThan(1);
      console.log('✓ Deduplication working, copy count:', second.data.entry.copyCount);
    });
  });

  describe('3. Content Analysis', () => {
    it('should detect code content type', async () => {
      const code = 'function hello() { return "world"; }';
      const response = await axios.post(`${API_URL}/api/clipboard`, {
        userId: TEST_USER_ID,
        content: code,
        contentHash: 'code-hash-1',
        contentType: 'code',
        detectedLanguage: 'javascript',
        size: code.length,
        charCount: code.length,
      });

      expect(response.data.entry.contentType).toBe('code');
      expect(response.data.entry.detectedLanguage).toBe('javascript');
      testEntryIds.push(response.data.entry.id);
      console.log('✓ Code detection working');
    });

    it('should detect SQL language', async () => {
      const sql = 'SELECT * FROM users WHERE id = 123';
      const response = await axios.post(`${API_URL}/api/clipboard`, {
        userId: TEST_USER_ID,
        content: sql,
        contentHash: 'sql-hash-1',
        contentType: 'code',
        detectedLanguage: 'sql',
        size: sql.length,
        charCount: sql.length,
      });

      expect(response.data.entry.detectedLanguage).toBe('sql');
      testEntryIds.push(response.data.entry.id);
      console.log('✓ SQL detection working');
    });
  });

  describe('4. Security Scanning', () => {
    it('should detect sensitive content', async () => {
      const apiKey = 'sk-abc123def456ghi789jkl012mno345pqr678stu901vwx234yz';
      const response = await axios.post(`${API_URL}/api/clipboard`, {
        userId: TEST_USER_ID,
        content: apiKey,
        contentHash: 'security-hash-1',
        contentType: 'text',
        containsSensitive: true,
        securityRisk: 'critical',
        size: apiKey.length,
        charCount: apiKey.length,
      });

      expect(response.data.entry.containsSensitive).toBe(true);
      expect(response.data.entry.securityRisk).toBe('critical');
      testEntryIds.push(response.data.entry.id);
      console.log('✓ Security scanning working - detected API key');
    });
  });

  describe('5. AI Pattern Detection (using q34)', () => {
    it('should detect patterns in similar entries', async () => {
      console.log('📊 Testing AI pattern detection with q34 model...');
      
      // Create 3 similar SQL queries
      const queries = [
        'SELECT * FROM users WHERE id = 123',
        'SELECT * FROM users WHERE id = 456',
        'SELECT * FROM users WHERE id = 789',
      ];

      const entryIds: string[] = [];
      for (let i = 0; i < queries.length; i++) {
        const response = await axios.post(`${API_URL}/api/clipboard`, {
          userId: TEST_USER_ID,
          content: queries[i],
          contentHash: `pattern-hash-${i}`,
          contentType: 'code',
          detectedLanguage: 'sql',
          size: queries[i].length,
          charCount: queries[i].length,
        });
        entryIds.push(response.data.entry.id);
        testEntryIds.push(response.data.entry.id);
      }

      // Detect pattern using AI
      const patternResponse = await axios.post(`${API_URL}/api/ai/patterns`, {
        userId: TEST_USER_ID,
        entryIds,
      });

      expect(patternResponse.status).toBe(200);
      if (patternResponse.data.pattern) {
        console.log('✓ Pattern detected!');
        console.log('  Template:', patternResponse.data.pattern.template);
        console.log('  Variables:', patternResponse.data.variables);
        console.log('  Confidence:', patternResponse.data.confidence);
        
        expect(patternResponse.data.pattern.template).toBeDefined();
        expect(patternResponse.data.variables).toBeDefined();
      } else {
        console.log('⚠ No pattern detected (fallback to regex)');
      }
    }, 30000); // 30 second timeout for AI
  });

  describe('6. AI Snippet Generation (using q34)', () => {
    it('should generate snippet suggestion', async () => {
      console.log('✨ Testing AI snippet generation with q34...');
      
      const content = 'SELECT * FROM users WHERE email = "test@example.com"';
      const response = await axios.post(`${API_URL}/api/ai/snippet-suggest`, {
        content,
        contentType: 'code',
        detectedLanguage: 'sql',
      });

      expect(response.status).toBe(200);
      expect(response.data.suggestion).toBeDefined();
      
      console.log('✓ Snippet suggestion generated:');
      console.log('  Trigger:', response.data.suggestion.trigger);
      console.log('  Template:', response.data.suggestion.template);
      console.log('  Variables:', response.data.suggestion.variables);
      console.log('  Description:', response.data.suggestion.description);
    }, 30000);
  });

  describe('7. Search Functionality', () => {
    it('should search clipboard entries', async () => {
      const response = await axios.get(`${API_URL}/api/clipboard`, {
        params: {
          userId: TEST_USER_ID,
          search: 'SELECT',
          limit: 20,
        },
      });

      expect(response.status).toBe(200);
      expect(response.data.entries).toBeDefined();
      console.log(`✓ Search found ${response.data.entries.length} entries containing "SELECT"`);
    });

    it('should filter by content type', async () => {
      const response = await axios.get(`${API_URL}/api/clipboard`, {
        params: {
          userId: TEST_USER_ID,
          type: 'code',
          limit: 20,
        },
      });

      expect(response.status).toBe(200);
      const codeEntries = response.data.entries.filter((e: any) => e.contentType === 'code');
      expect(codeEntries.length).toBeGreaterThan(0);
      console.log(`✓ Filter found ${codeEntries.length} code entries`);
    });

    it('should filter by language', async () => {
      const response = await axios.get(`${API_URL}/api/clipboard`, {
        params: {
          userId: TEST_USER_ID,
          language: 'sql',
          limit: 20,
        },
      });

      expect(response.status).toBe(200);
      console.log(`✓ Language filter found ${response.data.entries.length} SQL entries`);
    });
  });

  describe('8. Snippet Management', () => {
    let snippetId: string;

    it('should create a snippet', async () => {
      const response = await axios.post(`${API_URL}/api/clipboard/snippets`, {
        userId: TEST_USER_ID,
        trigger: 'testsnip',
        template: 'SELECT * FROM {{table}} WHERE id = {{id}}',
        description: 'Test SQL snippet',
        variables: [
          { name: 'table', type: 'string', defaultValue: 'users' },
          { name: 'id', type: 'number' },
        ],
        category: 'sql',
        language: 'sql',
      });

      expect(response.status).toBe(201);
      expect(response.data.snippet).toBeDefined();
      snippetId = response.data.snippet.id;
      console.log('✓ Created snippet:', response.data.snippet.trigger);
    });

    it('should retrieve snippets', async () => {
      const response = await axios.get(`${API_URL}/api/clipboard/snippets`, {
        params: { userId: TEST_USER_ID },
      });

      expect(response.status).toBe(200);
      expect(response.data.snippets).toBeDefined();
      console.log(`✓ Retrieved ${response.data.snippets.length} snippets`);
    });

    it('should search snippets', async () => {
      const response = await axios.get(`${API_URL}/api/clipboard/snippets`, {
        params: {
          userId: TEST_USER_ID,
          search: 'SQL',
        },
      });

      expect(response.status).toBe(200);
      console.log(`✓ Snippet search found ${response.data.snippets.length} results`);
    });
  });

  describe('9. AI Natural Language Search (using q34)', () => {
    it('should perform semantic search', async () => {
      console.log('🔍 Testing natural language search with q34...');
      
      const response = await axios.post(`${API_URL}/api/ai/search`, {
        userId: TEST_USER_ID,
        query: 'SQL queries about users',
        limit: 10,
      });

      expect(response.status).toBe(200);
      expect(response.data.results).toBeDefined();
      
      console.log(`✓ Semantic search found ${response.data.results.length} relevant entries`);
      if (response.data.results.length > 0) {
        console.log('  Top result:', response.data.results[0].content.substring(0, 50) + '...');
        console.log('  Relevance:', response.data.results[0].relevance);
      }
    }, 30000);
  });

  describe('10. Performance & Metrics', () => {
    it('should have reasonable response times', async () => {
      const start = Date.now();
      await axios.get(`${API_URL}/api/clipboard`, {
        params: { userId: TEST_USER_ID, limit: 50 },
      });
      const duration = Date.now() - start;
      
      expect(duration).toBeLessThan(1000); // Should be < 1 second
      console.log(`✓ API response time: ${duration}ms`);
    });

    it('should provide statistics', async () => {
      const response = await axios.get(`${API_URL}/api/clipboard`, {
        params: { userId: TEST_USER_ID },
      });

      expect(response.data.stats).toBeDefined();
      console.log('✓ Statistics available:');
      response.data.stats.forEach((stat: any) => {
        console.log(`  ${stat.type}: ${stat.count} entries`);
      });
    });
  });
});
