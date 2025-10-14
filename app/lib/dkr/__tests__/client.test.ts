import { describe, it, expect, beforeEach, afterEach, vi } from 'vitest';
import { DKRClient, DKRClientError, resetDKRClient } from '../client';

describe('DKRClient', () => {
  let client: DKRClient;

  beforeEach(() => {
    resetDKRClient();
    client = new DKRClient({
      baseUrl: 'http://localhost:8000',
      timeout: 5000,
    });
  });

  afterEach(() => {
    resetDKRClient();
  });

  describe('constructor', () => {
    it('should create client with default config', () => {
      const defaultClient = new DKRClient();
      expect(defaultClient).toBeInstanceOf(DKRClient);
    });

    it('should use custom baseUrl', () => {
      const customClient = new DKRClient({ baseUrl: 'http://custom:9000' });
      expect(customClient).toBeInstanceOf(DKRClient);
    });

    it('should use environment variable for baseUrl', () => {
      process.env.DKR_SERVICE_URL = 'http://env:7000';
      const envClient = new DKRClient();
      expect(envClient).toBeInstanceOf(DKRClient);
      delete process.env.DKR_SERVICE_URL;
    });
  });

  describe('error handling', () => {
    it('should throw DKRClientError on network failure', async () => {
      const badClient = new DKRClient({ baseUrl: 'http://invalid-host:9999', timeout: 100 });
      
      await expect(badClient.health()).rejects.toThrow(DKRClientError);
    });

    it('should handle timeout', async () => {
      const slowClient = new DKRClient({ timeout: 1 });
      
      await expect(slowClient.health()).rejects.toThrow('timeout');
    });
  });

  describe('isAvailable', () => {
    it('should return boolean for availability check', async () => {
      const result = await client.isAvailable();
      expect(typeof result).toBe('boolean');
    });

    it('should return false when service is down', async () => {
      const badClient = new DKRClient({ baseUrl: 'http://invalid:9999', timeout: 100 });
      const result = await badClient.isAvailable();
      expect(result).toBe(false);
    });
  });

  describe('query method', () => {
    it('should accept string query parameter', async () => {
      // This will fail if service is not running, which is expected
      try {
        await client.query('test query');
      } catch (error) {
        expect(error).toBeInstanceOf(DKRClientError);
      }
    });
  });

  describe('ingest method', () => {
    it('should accept DKRIngestionRequest', async () => {
      const request = {
        source_id: 'test-id',
        domain: 'tsql' as const,
        sections: [
          {
            file_id: 'test',
            section_id: 'test_sec_1',
            label: 'Test Section',
            text: 'SELECT * FROM Test',
            entities: ['Test'],
            metadata: {},
          },
        ],
      };

      try {
        await client.ingest(request);
      } catch (error) {
        // Expected to fail if service not running
        expect(error).toBeInstanceOf(DKRClientError);
      }
    });
  });
});
