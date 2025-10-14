/**
 * Vitest global test setup
 */

// Mock environment variables for tests
process.env.DATABASE_URL = process.env.DATABASE_URL || 'postgresql://test:test@localhost:5432/test';
process.env.OPENAI_API_KEY = process.env.OPENAI_API_KEY || 'sk-test-key';
process.env.DKR_SERVICE_URL = process.env.DKR_SERVICE_URL || 'http://localhost:8000';

// Global test utilities
global.testUtils = {
  wait: (ms: number) => new Promise(resolve => setTimeout(resolve, ms)),
};

declare global {
  var testUtils: {
    wait: (ms: number) => Promise<void>;
  };
}

export {};
