// @vitest-environment node
/// <reference types="vitest" />
import { POST } from '../route';
import { describe, it, expect } from 'vitest';
import { NextRequest } from 'next/server';
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

// Skip integration tests - they require database access
describe.skip('POST /api/upload (Integration)', () => {
  function buildRequest(file?: File): NextRequest {
    const formData = new FormData();
    if (file) {
      formData.append('file', file);
    }
    // Use a plain Request so undici sets the multipart boundary and Content-Type automatically
    const request = new Request('http://localhost/api/upload', {
      method: 'POST',
      body: formData,
    });
    // Add nextUrl property for rate limiting
    (request as any).nextUrl = new URL('http://localhost/api/upload');
    // Cast to NextRequest for typing; handler only uses web-standard methods like formData()
    return request as unknown as NextRequest;
  }

  it('should upload a valid SQL file and create snippets in the database', async () => {
    const content = 'SELECT * FROM table1;\nGO\nSELECT * FROM table2;';
    const file = new File([content], 'test-file.sql', { type: 'application/sql' });
    const request = buildRequest(file);

    const response = await POST(request);
    const body = await response.json();

    expect(response.status).toBe(200);
    expect(body.success).toBe(true);
    expect(body.createdCount).toBe(2);
    expect(body.snippetIds).toHaveLength(2);

    // Verify snippets were created in the database
    const snippets = await prisma.snippet.findMany({
      where: { id: { in: body.snippetIds } },
    });
    expect(snippets).toHaveLength(2);
    expect(snippets[0].content).toBe('SELECT * FROM table1;');
    expect(snippets[1].content).toBe('SELECT * FROM table2;');
    expect(snippets[0].fileName).toBe('test-file.sql');
  });

  it('should return 400 if no file is provided', async () => {
    const request = buildRequest();
    const response = await POST(request);
    const body = await response.json();

    expect(response.status).toBe(400);
    expect(body.error).toBe('No file provided');
  });

  it('should return 400 for an invalid file type', async () => {
    const file = new File(['dummy content'], 'test.zip', { type: 'application/zip' });
    const request = buildRequest(file);
    const response = await POST(request);
    const body = await response.json();

    expect(response.status).toBe(400);
    expect(body.error).toContain('Invalid file type');
  });

  it('should return 400 for a file that is too large', async () => {
    const largeContent = 'a'.repeat(6 * 1024 * 1024);
    const file = new File([largeContent], 'large.sql', { type: 'application/sql' });
    const request = buildRequest(file);
    const response = await POST(request);
    const body = await response.json();

    expect(response.status).toBe(400);
    expect(body.error).toContain('File too large');
  });
});
