import { describe, it, expect, vi, beforeEach } from 'vitest';
import { POST } from '../ingest/route';
import { NextRequest } from 'next/server';

// Mock the DKR service
vi.mock('@/lib/dkr/service', () => ({
  getDKRService: vi.fn(() => ({
    ingestSnippet: vi.fn(async (snippetId: string) => {
      if (snippetId === 'valid-id') {
        return {
          success: true,
          kuCount: 5,
          entityCount: 10,
          relationCount: 3,
          avgConfidence: 0.85,
          errors: [],
        };
      }
      return {
        success: false,
        kuCount: 0,
        entityCount: 0,
        relationCount: 0,
        avgConfidence: 0,
        errors: ['Snippet not found'],
      };
    }),
  })),
}));

describe('POST /api/dkr/ingest', () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('should ingest valid snippet successfully', async () => {
    const request = new NextRequest('http://localhost:3000/api/dkr/ingest', {
      method: 'POST',
      body: JSON.stringify({ snippetId: 'valid-id' }),
    });

    const response = await POST(request);
    const data = await response.json();

    expect(response.status).toBe(200);
    expect(data.success).toBe(true);
    expect(data.data).toHaveProperty('kuCount', 5);
    expect(data.data).toHaveProperty('entityCount', 10);
  });

  it('should return 500 on ingestion failure', async () => {
    const request = new NextRequest('http://localhost:3000/api/dkr/ingest', {
      method: 'POST',
      body: JSON.stringify({ snippetId: 'invalid-id' }),
    });

    const response = await POST(request);
    const data = await response.json();

    expect(response.status).toBe(500);
    expect(data).toHaveProperty('error');
  });

  it('should return 400 on invalid request', async () => {
    const request = new NextRequest('http://localhost:3000/api/dkr/ingest', {
      method: 'POST',
      body: JSON.stringify({ invalid: 'data' }),
    });

    const response = await POST(request);
    const data = await response.json();

    expect(response.status).toBe(400);
    expect(data.error).toBe('Invalid request');
  });

  it('should return 400 on empty body', async () => {
    const request = new NextRequest('http://localhost:3000/api/dkr/ingest', {
      method: 'POST',
      body: JSON.stringify({}),
    });

    const response = await POST(request);
    expect(response.status).toBe(400);
  });
});
