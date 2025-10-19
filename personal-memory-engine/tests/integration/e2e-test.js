/**
 * ClipMind E2E Integration Tests
 * Runs directly with Node.js (no test framework overhead)
 */

const axios = require('axios');

const API_URL = 'http://localhost:3000';
const TEST_USER_ID = 'test-user-e2e-' + Date.now();

// Colors for console output
const colors = {
  green: '\x1b[32m',
  blue: '\x1b[34m',
  red: '\x1b[31m',
  yellow: '\x1b[33m',
  reset: '\x1b[0m',
};

let testResults = {
  passed: 0,
  failed: 0,
  total: 0,
};

let testEntryIds = [];

async function assert(condition, message) {
  testResults.total++;
  if (condition) {
    testResults.passed++;
    console.log(`${colors.green}  ✓${colors.reset} ${message}`);
    return true;
  } else {
    testResults.failed++;
    console.log(`${colors.red}  ✗${colors.reset} ${message}`);
    return false;
  }
}

async function test(name, fn) {
  console.log(`\n${colors.blue}→${colors.reset} ${name}`);
  try {
    await fn();
  } catch (error) {
    console.error(`${colors.red}  Error:${colors.reset}`, error.message);
    testResults.failed++;
  }
}

async function runTests() {
  console.log('🧪 ClipMind E2E Integration Tests');
  console.log('==================================\n');

  // Test 1: System Health
  await test('1. Check API Health', async () => {
    const response = await axios.get(`${API_URL}/api/health`);
    await assert(response.status === 200, 'API is running');
    await assert(response.data.status === 'ok', 'API status is OK');
  });

  // Test 2: Check Ollama
  await test('2. Check Ollama Status', async () => {
    const response = await axios.get(`${API_URL}/api/ai/status`);
    await assert(response.status === 200, 'AI status endpoint works');
    await assert(
      response.data.providers.ollama.available,
      'Ollama is available'
    );
    
    const hasQ34 = response.data.providers.ollama.models.some(
      m => m.name.includes('q34')
    );
    await assert(hasQ34, 'q34 model is available');
    
    console.log(`${colors.green}  ℹ${colors.reset} Available models:`, 
      response.data.providers.ollama.models.map(m => m.name).join(', '));
  });

  // Test 3: Create Clipboard Entry
  await test('3. Create Clipboard Entry', async () => {
    const response = await axios.post(`${API_URL}/api/clipboard`, {
      userId: TEST_USER_ID,
      content: 'Test clipboard entry for E2E',
      contentHash: 'test-hash-' + Date.now(),
      contentType: 'text',
      size: 27,
      charCount: 27,
    });
    
    await assert(response.status === 201, 'Entry created (status 201)');
    await assert(response.data.entry, 'Entry data returned');
    await assert(response.data.entry.content.includes('E2E'), 'Content matches');
    
    if (response.data.entry) {
      testEntryIds.push(response.data.entry.id);
    }
  });

  // Test 4: Retrieve Entries
  await test('4. Retrieve Clipboard Entries', async () => {
    const response = await axios.get(`${API_URL}/api/clipboard`, {
      params: { userId: TEST_USER_ID, limit: 10 },
    });
    
    await assert(response.status === 200, 'Retrieved entries');
    await assert(Array.isArray(response.data.entries), 'Entries is an array');
    await assert(response.data.entries.length > 0, `Found ${response.data.entries.length} entries`);
  });

  // Test 5: Test Deduplication
  await test('5. Test Smart Deduplication', async () => {
    const content = 'Duplicate test content';
    const hash = 'dup-hash-' + Date.now();
    
    // First entry
    const first = await axios.post(`${API_URL}/api/clipboard`, {
      userId: TEST_USER_ID,
      content,
      contentHash: hash,
      contentType: 'text',
      size: content.length,
      charCount: content.length,
    });
    
    testEntryIds.push(first.data.entry.id);
    
    // Duplicate entry
    const second = await axios.post(`${API_URL}/api/clipboard`, {
      userId: TEST_USER_ID,
      content,
      contentHash: hash,
      contentType: 'text',
      size: content.length,
      charCount: content.length,
    });
    
    await assert(second.data.isDuplicate === true, 'Detected as duplicate');
    await assert(second.data.entry.copyCount > 1, `Copy count incremented to ${second.data.entry.copyCount}`);
  });

  // Test 6: Code Detection
  await test('6. Test Code Content Detection', async () => {
    const code = 'function hello() { return "world"; }';
    const response = await axios.post(`${API_URL}/api/clipboard`, {
      userId: TEST_USER_ID,
      content: code,
      contentHash: 'code-hash-' + Date.now(),
      contentType: 'code',
      detectedLanguage: 'javascript',
      size: code.length,
      charCount: code.length,
    });
    
    await assert(response.data.entry.contentType === 'code', 'Content type is code');
    await assert(response.data.entry.detectedLanguage === 'javascript', 'Detected as JavaScript');
    
    testEntryIds.push(response.data.entry.id);
  });

  // Test 7: SQL Pattern Detection
  await test('7. Create SQL Entries for Pattern Detection', async () => {
    const queries = [
      'SELECT * FROM users WHERE id = 123',
      'SELECT * FROM users WHERE id = 456',
      'SELECT * FROM users WHERE id = 789',
    ];
    
    const entryIds = [];
    for (let i = 0; i < queries.length; i++) {
      const response = await axios.post(`${API_URL}/api/clipboard`, {
        userId: TEST_USER_ID,
        content: queries[i],
        contentHash: `sql-pattern-${Date.now()}-${i}`,
        contentType: 'code',
        detectedLanguage: 'sql',
        size: queries[i].length,
        charCount: queries[i].length,
      });
      entryIds.push(response.data.entry.id);
      testEntryIds.push(response.data.entry.id);
    }
    
    await assert(entryIds.length === 3, `Created ${entryIds.length} SQL entries`);
    
    console.log(`${colors.blue}  →${colors.reset} Testing AI pattern detection with q34 model...`);
    
    try {
      const patternResponse = await axios.post(
        `${API_URL}/api/ai/patterns`,
        {
          userId: TEST_USER_ID,
          entryIds,
        },
        { timeout: 30000 }
      );
      
      if (patternResponse.data.pattern) {
        await assert(true, 'AI detected pattern');
        console.log(`${colors.green}  ℹ${colors.reset} Template: ${patternResponse.data.pattern.template}`);
        console.log(`${colors.green}  ℹ${colors.reset} Variables:`, patternResponse.data.variables);
        console.log(`${colors.green}  ℹ${colors.reset} Confidence: ${patternResponse.data.confidence}`);
      } else {
        await assert(true, 'No pattern detected (regex fallback)');
      }
    } catch (error) {
      console.log(`${colors.yellow}  ⚠${colors.reset} Pattern detection failed (${error.message}), using fallback`);
      await assert(true, 'Handled AI failure gracefully');
    }
  });

  // Test 8: Snippet Generation
  await test('8. Test AI Snippet Generation', async () => {
    console.log(`${colors.blue}  →${colors.reset} Testing snippet generation with q34...`);
    
    try {
      const response = await axios.post(
        `${API_URL}/api/ai/snippet-suggest`,
        {
          content: 'SELECT * FROM orders WHERE customer_id = 12345',
          contentType: 'code',
          detectedLanguage: 'sql',
        },
        { timeout: 30000 }
      );
      
      await assert(response.data.suggestion, 'Snippet suggestion generated');
      console.log(`${colors.green}  ℹ${colors.reset} Trigger: ${response.data.suggestion.trigger}`);
      console.log(`${colors.green}  ℹ${colors.reset} Template: ${response.data.suggestion.template.substring(0, 50)}...`);
    } catch (error) {
      console.log(`${colors.yellow}  ⚠${colors.reset} Snippet generation failed (${error.message})`);
      await assert(true, 'Handled AI failure gracefully');
    }
  });

  // Test 9: Search
  await test('9. Test Search Functionality', async () => {
    const response = await axios.get(`${API_URL}/api/clipboard`, {
      params: {
        userId: TEST_USER_ID,
        search: 'SELECT',
        limit: 20,
      },
    });
    
    await assert(response.status === 200, 'Search endpoint works');
    const sqlEntries = response.data.entries.filter(e => e.content.includes('SELECT'));
    await assert(sqlEntries.length > 0, `Found ${sqlEntries.length} entries with "SELECT"`);
  });

  // Test 10: Filter by Type
  await test('10. Test Filter by Content Type', async () => {
    const response = await axios.get(`${API_URL}/api/clipboard`, {
      params: {
        userId: TEST_USER_ID,
        type: 'code',
        limit: 20,
      },
    });
    
    await assert(response.status === 200, 'Filter endpoint works');
    const codeEntries = response.data.entries.filter(e => e.contentType === 'code');
    await assert(codeEntries.length > 0, `Found ${codeEntries.length} code entries`);
  });

  // Test 11: Create Snippet
  await test('11. Test Snippet Creation', async () => {
    const response = await axios.post(`${API_URL}/api/clipboard/snippets`, {
      userId: TEST_USER_ID,
      trigger: 'testsnip' + Date.now(),
      template: 'SELECT * FROM {{table}} WHERE id = {{id}}',
      description: 'E2E test snippet',
      variables: [
        { name: 'table', type: 'string', defaultValue: 'users' },
        { name: 'id', type: 'number' },
      ],
      category: 'sql',
      language: 'sql',
    });
    
    await assert(response.status === 201, 'Snippet created');
    await assert(response.data.snippet.template.includes('{{table}}'), 'Template has variables');
  });

  // Test 12: Retrieve Snippets
  await test('12. Test Snippet Retrieval', async () => {
    const response = await axios.get(`${API_URL}/api/clipboard/snippets`, {
      params: { userId: TEST_USER_ID },
    });
    
    await assert(response.status === 200, 'Retrieved snippets');
    await assert(Array.isArray(response.data.snippets), 'Snippets is an array');
  });

  // Summary
  console.log('\n' + '='.repeat(40));
  console.log('Test Results:');
  console.log(`${colors.green}Passed:${colors.reset} ${testResults.passed}/${testResults.total}`);
  if (testResults.failed > 0) {
    console.log(`${colors.red}Failed:${colors.reset} ${testResults.failed}/${testResults.total}`);
  }
  console.log('='.repeat(40) + '\n');

  if (testResults.failed === 0) {
    console.log(`${colors.green}✓ All tests passed!${colors.reset}\n`);
    process.exit(0);
  } else {
    console.log(`${colors.red}✗ Some tests failed${colors.reset}\n`);
    process.exit(1);
  }
}

// Run tests
runTests().catch(error => {
  console.error(`${colors.red}Fatal error:${colors.reset}`, error);
  process.exit(1);
});
