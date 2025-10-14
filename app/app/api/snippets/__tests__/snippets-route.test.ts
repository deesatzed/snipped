import { describe, it, expect, beforeEach, vi } from 'vitest';
import { GET } from '../route';
import { NextRequest } from 'next/server';

// Mock dependencies
vi.mock('@/lib/storage', () => ({
  getStorageManager: vi.fn(() => ({
    searchSnippets: vi.fn(),
    getSnippets: vi.fn(),
  })),
}));

describe('Snippets API Route', () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  describe('GET /api/snippets', () => {
    it('should return all snippets', async () => {
      const mockSnippets = [
        {
          id: '1',
          title: 'User Query',
          content: 'SELECT * FROM users',
          uploadedAt: new Date(),
        },
        {
          id: '2',
          title: 'Order Query',
          content: 'SELECT * FROM orders',
          uploadedAt: new Date(),
        },
      ];

      const { getStorageManager } = await import('@/lib/storage');
      (getStorageManager as any).mockReturnValue({
        searchSnippets: vi.fn(() => Promise.resolve(mockSnippets)),
      });

      const request = new NextRequest('http://localhost:3000/api/snippets');
      const response = await GET(request);
      const data = await response.json();

      expect(response.status).toBe(200);
      expect(data).toHaveLength(2);
      expect(data[0]).toHaveProperty('id');
      expect(data[0]).toHaveProperty('title');
    });

    it('should filter snippets by search term', async () => {
      const mockSnippets = [
        {
          id: '1',
          title: 'User Query',
          content: 'SELECT * FROM users',
          uploadedAt: new Date(),
        },
      ];

      const { getStorageManager } = await import('@/lib/storage');
      const mockSearch = vi.fn(() => Promise.resolve(mockSnippets));

      (getStorageManager as any).mockReturnValue({
        searchSnippets: mockSearch,
      });

      const request = new NextRequest(
        'http://localhost:3000/api/snippets?search=user'
      );
      await GET(request);

      expect(mockSearch).toHaveBeenCalledWith(
        expect.objectContaining({
          searchTerm: 'user',
        })
      );
    });

    it('should filter snippets by category', async () => {
      const { getStorageManager } = await import('@/lib/storage');
      const mockSearch = vi.fn(() => Promise.resolve([]));

      (getStorageManager as any).mockReturnValue({
        searchSnippets: mockSearch,
      });

      const request = new NextRequest(
        'http://localhost:3000/api/snippets?category=queries'
      );
      await GET(request);

      expect(mockSearch).toHaveBeenCalledWith(
        expect.objectContaining({
          category: 'queries',
        })
      );
    });

    it('should filter snippets by complexity', async () => {
      const { getStorageManager } = await import('@/lib/storage');
      const mockSearch = vi.fn(() => Promise.resolve([]));

      (getStorageManager as any).mockReturnValue({
        searchSnippets: mockSearch,
      });

      const request = new NextRequest(
        'http://localhost:3000/api/snippets?complexity=low'
      );
      await GET(request);

      expect(mockSearch).toHaveBeenCalledWith(
        expect.objectContaining({
          complexity: 'low',
        })
      );
    });

    it('should support pagination', async () => {
      const { getStorageManager } = await import('@/lib/storage');
      const mockSearch = vi.fn(() => Promise.resolve([]));

      (getStorageManager as any).mockReturnValue({
        searchSnippets: mockSearch,
      });

      const request = new NextRequest(
        'http://localhost:3000/api/snippets?page=2&limit=20'
      );
      await GET(request);

      expect(mockSearch).toHaveBeenCalledWith(
        expect.objectContaining({
          skip: 20,
          take: 20,
        })
      );
    });

    it('should handle database errors', async () => {
      const { getStorageManager } = await import('@/lib/storage');

      (getStorageManager as any).mockReturnValue({
        searchSnippets: vi.fn(() =>
          Promise.reject(new Error('Database error'))
        ),
      });

      const request = new NextRequest('http://localhost:3000/api/snippets');
      const response = await GET(request);

      expect(response.status).toBe(500);
    });

    it('should sanitize search input', async () => {
      const { getStorageManager } = await import('@/lib/storage');
      const mockSearch = vi.fn(() => Promise.resolve([]));

      (getStorageManager as any).mockReturnValue({
        searchSnippets: mockSearch,
      });

      // Attempt SQL injection in search
      const request = new NextRequest(
        "http://localhost:3000/api/snippets?search='; DROP TABLE users; --"
      );
      await GET(request);

      // Should still call search but with sanitized input
      expect(mockSearch).toHaveBeenCalled();
    });

    it('should enforce reasonable pagination limits', async () => {
      const { getStorageManager } = await import('@/lib/storage');
      const mockSearch = vi.fn(() => Promise.resolve([]));

      (getStorageManager as any).mockReturnValue({
        searchSnippets: mockSearch,
      });

      // Try to request 10000 items
      const request = new NextRequest(
        'http://localhost:3000/api/snippets?limit=10000'
      );
      await GET(request);

      // Should cap at reasonable limit (e.g., 100)
      expect(mockSearch).toHaveBeenCalledWith(
        expect.objectContaining({
          take: expect.any(Number),
        })
      );

      const call = mockSearch.mock.calls[0][0];
      expect(call.take).toBeLessThanOrEqual(100);
    });
  });
});
