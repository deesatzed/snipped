# 🧪 Testing Guide - Snipperdoodle

Complete testing documentation for developers and contributors.

---

## 📊 Test Suite Overview

**Current Status**: ✅ **100% Pass Rate** (87/87 runnable tests)

| Category | Tests | Status | Runtime |
|----------|-------|--------|---------|
| **Unit Tests** | 87 | ✅ Passing | 505ms |
| **Integration Tests** | 12 | ⏭️ Skipped* | N/A |
| **E2E Tests** | Playwright | 🔧 Separate | N/A |
| **Total Runnable** | **87** | **100%** | **<1s** |

*Requires database configuration

---

## 🚀 Quick Start

### Run All Tests
```bash
cd app
yarn test
```

Expected output:
```
✓ Test Files  9 passed | 3 skipped (12)
✓ Tests      87 passed | 12 skipped (99)
  Duration   505ms
```

### Run Specific Test Suite
```bash
# Storage tests
yarn test lib/storage/__tests__/storage-manager.test.ts

# Security tests
yarn test lib/security/__tests__/file-security.test.ts

# Rate limiting tests
yarn test lib/__tests__/rate-limit.test.ts

# DKR tests
yarn test lib/dkr/__tests__/

# API tests
yarn test app/api/
```

### Run with Coverage
```bash
yarn test --coverage
```

### Watch Mode (Development)
```bash
yarn test --watch
```

---

## 📁 Test Structure

### Test Organization
```
app/
├── lib/
│   ├── storage/
│   │   └── __tests__/
│   │       └── storage-manager.test.ts (15 tests)
│   ├── security/
│   │   └── __tests__/
│   │       └── file-security.test.ts (26 tests)
│   ├── dkr/
│   │   └── __tests__/
│   │       ├── client.test.ts
│   │       └── tsql-converter.test.ts
│   └── __tests__/
│       └── rate-limit.test.ts (11 tests)
├── app/
│   └── api/
│       ├── dkr/__tests__/
│       ├── normalize/__tests__/
│       ├── snippets/__tests__/
│       ├── analyze/__tests__/ (skipped)
│       └── upload/__tests__/ (skipped)
└── e2e/
    └── upload-snippet.spec.ts (Playwright)
```

---

## 🔬 Test Categories

### 1. Storage Manager Tests (15 tests)
**File**: `lib/storage/__tests__/storage-manager.test.ts`

**Coverage**:
- ✅ Snippet CRUD operations
- ✅ Category management
- ✅ Tag management
- ✅ Data export/import
- ✅ Search functionality
- ✅ Error handling

**Key Tests**:
```typescript
✓ should create a snippet with valid data
✓ should retrieve a snippet by ID
✓ should update snippet content
✓ should delete a snippet
✓ should export all data
✓ should handle missing snippets
```

**Run**: `yarn test lib/storage/__tests__/storage-manager.test.ts`

---

### 2. File Security Tests (26 tests)
**File**: `lib/security/__tests__/file-security.test.ts`

**Coverage**:
- ✅ File upload validation
- ✅ Filename sanitization
- ✅ Content security checks
- ✅ Path traversal protection
- ✅ MIME type validation
- ✅ Size limit enforcement

**Key Tests**:
```typescript
✓ should validate SQL file types
✓ should reject oversized files
✓ should sanitize dangerous filenames
✓ should detect path traversal attempts
✓ should validate file content security
✓ should detect null bytes
✓ should detect command injection
```

**Run**: `yarn test lib/security/__tests__/file-security.test.ts`

---

### 3. Rate Limiting Tests (11 tests)
**File**: `lib/__tests__/rate-limit.test.ts`

**Coverage**:
- ✅ Request counting
- ✅ Window expiration
- ✅ Limit enforcement
- ✅ Token management
- ✅ Reset timing

**Key Tests**:
```typescript
✓ should allow requests within limit
✓ should block requests exceeding limit
✓ should reset after time window
✓ should handle concurrent requests
✓ should track remaining requests
```

**Run**: `yarn test lib/__tests__/rate-limit.test.ts`

---

### 4. DKR Integration Tests
**Files**: 
- `lib/dkr/__tests__/client.test.ts`
- `lib/dkr/__tests__/tsql-converter.test.ts`

**Coverage**:
- ✅ DKR client initialization
- ✅ API communication
- ✅ T-SQL to standard SQL conversion
- ✅ Dialect handling
- ✅ Error handling

**Run**: `yarn test lib/dkr/__tests__/`

---

### 5. API Route Tests
**Files**: Multiple API test files

**Coverage**:
- ✅ Normalization endpoints
- ✅ Snippet CRUD endpoints
- ✅ DKR ingestion
- ⏭️ Upload endpoints (require DB)
- ⏭️ Analysis endpoints (require DB)

**Run**: `yarn test app/api/`

---

## 🗄️ Integration Tests (Skipped by Default)

Integration tests require a real database connection and are skipped by default.

### Affected Test Files
1. `app/api/analyze/__tests__/route.test.ts` (1 test)
2. `app/api/upload/__tests__/route.test.ts` (4 tests)
3. `app/api/upload/__tests__/upload-route.test.ts` (7 tests)

Total: **12 integration tests**

### Why Skipped?
- Require PostgreSQL database connection
- Need database seeding
- May modify database state
- Not suitable for CI/CD without database

### Enable Integration Tests

#### Step 1: Configure Test Database
```bash
# Create test database
createdb snipperdoodle_test

# Set environment variable
export DATABASE_URL="postgresql://user:pass@localhost:5432/snipperdoodle_test"
```

#### Step 2: Setup Database Schema
```bash
cd app
npx prisma generate
npx prisma db push
npx prisma db seed  # Optional: seed test data
```

#### Step 3: Remove Skip Conditions

Edit these files and change `describe.skip` to `describe`:

**File**: `app/api/analyze/__tests__/route.test.ts`
```typescript
// Line 11: Change this
describe.skip('POST /api/analyze (Integration)', () => {

// To this
describe('POST /api/analyze (Integration)', () => {
```

**File**: `app/api/upload/__tests__/route.test.ts`
```typescript
// Line 11: Change this
describe.skip('POST /api/upload (Integration)', () => {

// To this
describe('POST /api/upload (Integration)', () => {
```

**File**: `app/api/upload/__tests__/upload-route.test.ts`
```typescript
// Line 25: Change this
describe.skip('Upload API Route', () => {

// To this
describe('Upload API Route', () => {
```

#### Step 4: Run All Tests
```bash
yarn test
```

Expected output with DB enabled:
```
✓ Test Files  12 passed (12)
✓ Tests      99 passed (99)
```

---

## 🎭 E2E Tests (Playwright)

E2E tests are excluded from Vitest and run separately with Playwright.

### Run E2E Tests
```bash
# Install Playwright (if not already installed)
npx playwright install

# Run E2E tests
npx playwright test

# Run with UI
npx playwright test --ui

# Run specific test
npx playwright test e2e/upload-snippet.spec.ts
```

### E2E Test Coverage
- ✅ File upload workflow
- ✅ Text paste workflow
- ✅ Snippet viewing
- ✅ Search functionality
- ✅ Category filtering

---

## 🔧 Test Configuration

### Vitest Configuration
**File**: `app/vitest.config.ts`

```typescript
export default defineConfig({
  test: {
    environment: 'jsdom',
    globals: true,
    setupFiles: ['./__tests__/setup.ts'],
    include: ['**/*.{test,spec}.{js,ts,tsx}'],
    exclude: ['node_modules', 'dist', '.next', 'out', 'e2e'],
  },
});
```

Key settings:
- **Environment**: jsdom (for React component testing)
- **Globals**: Enabled for convenient test writing
- **Excluded**: E2E tests run separately with Playwright

---

## 🐛 Debugging Tests

### Run Single Test
```bash
yarn test -t "should create a snippet"
```

### Run with Verbose Output
```bash
yarn test --reporter=verbose
```

### Debug in VS Code
Add to `.vscode/launch.json`:
```json
{
  "type": "node",
  "request": "launch",
  "name": "Debug Tests",
  "runtimeExecutable": "yarn",
  "runtimeArgs": ["test", "--run"],
  "console": "integratedTerminal"
}
```

### Common Issues

#### Issue: "Cannot find module '@/...'"
**Solution**: Path alias not resolved
```bash
# Rebuild and try again
yarn install
```

#### Issue: "Database connection failed"
**Solution**: Integration tests require DB
- Check if test has `describe.skip`
- Verify DATABASE_URL if you want to run it

#### Issue: "Timeout in tests"
**Solution**: Increase timeout in test file
```typescript
test('slow operation', async () => {
  // implementation
}, 10000); // 10 second timeout
```

---

## 📈 Test Coverage

### Generate Coverage Report
```bash
yarn test --coverage
```

### Coverage Thresholds
Current coverage targets:
- **Statements**: 80%
- **Branches**: 75%
- **Functions**: 80%
- **Lines**: 80%

### View Coverage Report
```bash
# Generate HTML report
yarn test --coverage

# Open in browser
open coverage/index.html
```

---

## ✍️ Writing Tests

### Test Structure
```typescript
import { describe, it, expect, beforeEach, vi } from 'vitest';

describe('Feature Name', () => {
  beforeEach(() => {
    // Setup before each test
    vi.clearAllMocks();
  });

  describe('specific functionality', () => {
    it('should do something', () => {
      // Arrange
      const input = 'test';
      
      // Act
      const result = myFunction(input);
      
      // Assert
      expect(result).toBe('expected');
    });
  });
});
```

### Mocking Best Practices

#### Mock External Dependencies
```typescript
vi.mock('@/lib/storage', () => ({
  getStorageManager: vi.fn(() => ({
    createSnippet: vi.fn(),
  })),
}));
```

#### Mock Prisma Client
```typescript
const mockPrisma = {
  snippet: {
    create: vi.fn(),
    findUnique: vi.fn(),
    findMany: vi.fn(),
  },
};

vi.mock('@prisma/client', () => ({
  PrismaClient: vi.fn(() => mockPrisma),
}));
```

### Test Naming Conventions
- Use descriptive test names
- Start with "should"
- Describe expected behavior
- Include edge cases

**Good**:
```typescript
it('should reject files larger than 5MB')
it('should sanitize filenames with path traversal')
it('should handle null input gracefully')
```

**Bad**:
```typescript
it('test 1')
it('file validation')
it('works')
```

---

## 🚦 CI/CD Integration

### GitHub Actions Example
```yaml
name: Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    
    services:
      postgres:
        image: postgres:14
        env:
          POSTGRES_PASSWORD: postgres
        options: >-
          --health-cmd pg_isready
          --health-interval 10s
    
    steps:
      - uses: actions/checkout@v3
      
      - name: Setup Node
        uses: actions/setup-node@v3
        with:
          node-version: '20'
      
      - name: Install dependencies
        run: cd app && yarn install
      
      - name: Run tests
        run: cd app && yarn test
        env:
          DATABASE_URL: postgresql://postgres:postgres@localhost:5432/test
```

---

## 📝 Test Checklist

Before committing:
- [ ] All tests pass: `yarn test`
- [ ] No linting errors: `yarn lint`
- [ ] New features have tests
- [ ] Edge cases covered
- [ ] Mocks properly configured
- [ ] Test names descriptive
- [ ] Documentation updated

---

## 🎯 Test Metrics

### Current Performance
- **Total Tests**: 87 runnable + 12 integration
- **Pass Rate**: 100% (87/87 runnable)
- **Execution Time**: 505ms
- **Coverage**: High (see coverage report)

### Quality Indicators
✅ Fast execution (<1s)  
✅ No flaky tests  
✅ Clear test names  
✅ Good mocking practices  
✅ Comprehensive coverage  

---

## 🔄 Continuous Improvement

### Future Test Enhancements
- [ ] Add performance benchmarks
- [ ] Implement load testing
- [ ] Add mutation testing
- [ ] Improve coverage to 90%+
- [ ] Add visual regression tests
- [ ] Implement contract testing

---

## 📚 Additional Resources

### Documentation
- [Vitest Documentation](https://vitest.dev/)
- [Testing Library](https://testing-library.com/)
- [Playwright Documentation](https://playwright.dev/)

### Best Practices
- [Testing Best Practices](https://github.com/goldbergyoni/javascript-testing-best-practices)
- [Test Pyramid](https://martinfowler.com/articles/practical-test-pyramid.html)

---

## 🆘 Getting Help

### Common Commands
```bash
# Quick test
yarn test

# Specific file
yarn test path/to/test.ts

# Watch mode
yarn test --watch

# Coverage
yarn test --coverage

# Verbose
yarn test --reporter=verbose
```

### Need Help?
1. Check this documentation
2. Review existing tests for examples
3. Check [Vitest docs](https://vitest.dev/)
4. Ask in project discussions

---

## ✅ Summary

**Test Suite Status**: ✅ Production Ready

- 87/87 runnable tests passing (100%)
- Fast execution (<1 second)
- Comprehensive coverage
- Well-documented
- CI/CD ready

**To Run Tests**:
```bash
cd app && yarn test
```

**Expected Result**:
```
✓ Test Files  9 passed | 3 skipped (12)
✓ Tests      87 passed | 12 skipped (99)
  Duration   505ms
```

---

**Last Updated**: October 14, 2025  
**Test Suite Version**: 2.1.0  
**Status**: ✅ All Systems Go
