// @vitest-environment node
/// <reference types="vitest" />
import { POST } from '../route';
import { describe, it, expect, beforeAll } from 'vitest';
import { NextRequest } from 'next/server';
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

// Skip integration tests - they require database access
describe.skip('POST /api/analyze (Integration)', () => {
  let snippetId: string;

  beforeAll(async () => {
    // Ensure we use a widely-available model to avoid 404/401 on first attempt
    if (!process.env.LLM_MODEL) process.env.LLM_MODEL = 'gpt-4o-mini'
    const snippet = await prisma.snippet.create({
      data: {
        title: 'Test Snippet for Analysis',
        content: 'SELECT CustomerName, City, Country FROM Customers;',
        fileName: 'test.sql',
        fileSize: 55,
        sqlDialect: 'SQL Server 2014',
        analysisStatus: 'pending',
        uploadedAt: new Date(),
        lastViewed: new Date(),
        viewCount: 0,
      },
    });
    snippetId = snippet.id;
  });

  it('should analyze a snippet, update it, and create related categories and tags', async () => {
    if (!process.env.OPENAI_API_KEY) {
      console.warn('Skipping analysis integration test: OPENAI_API_KEY is not set.');
      return;
    }

    const req = new Request('http://localhost/api/analyze', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ snippetId }),
    })
    const request = req as unknown as NextRequest

    const response = await POST(request);
    expect(response.ok).toBe(true);

    if (response.body) {
      const reader = response.body.getReader();
      while (true) {
        const { done } = await reader.read();
        if (done) break;
      }
    }

    const updatedSnippet = await prisma.snippet.findUnique({
      where: { id: snippetId },
      include: {
        categories: { include: { category: true } },
        tags: { include: { tag: true } },
      },
    });

    expect(updatedSnippet).toBeDefined();
    expect(updatedSnippet?.analysisStatus).toBe('completed');
    expect(updatedSnippet?.purpose).not.toBeNull();
    expect(updatedSnippet?.complexity).not.toBeNull();
    expect(updatedSnippet?.primaryCategory).not.toBeNull();
    expect(updatedSnippet?.categories.length).toBeGreaterThan(0);
    expect(updatedSnippet?.tags.length).toBeGreaterThan(0);

  }, 30000);
});
