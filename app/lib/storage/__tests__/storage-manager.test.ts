import { describe, it, expect, beforeEach, afterEach, vi } from 'vitest';
import { PrismaClient } from '@prisma/client';

// Create mock prisma client
const mockPrisma = {
  snippet: {
    create: vi.fn(),
    findUnique: vi.fn(),
    findMany: vi.fn(),
    update: vi.fn(),
    delete: vi.fn(),
  },
  category: {
    create: vi.fn(),
    findMany: vi.fn(),
  },
  tag: {
    create: vi.fn(),
    findMany: vi.fn(),
  },
  snippetCategory: {
    create: vi.fn(),
  },
  snippetTag: {
    create: vi.fn(),
  },
  configuration: {
    findMany: vi.fn(),
  },
};

// Mock Prisma module
vi.mock('@prisma/client', () => ({
  PrismaClient: vi.fn(() => mockPrisma),
}));

// Import after mocking
const { StorageManager } = await import('../index');

describe('StorageManager', () => {
  let storage: StorageManager;

  beforeEach(() => {
    storage = new StorageManager();
  });

  afterEach(() => {
    vi.clearAllMocks();
  });

  describe('createSnippet', () => {
    it('should create a snippet with required fields', async () => {
      const snippetData = {
        title: 'Test Snippet',
        content: 'SELECT * FROM users',
      };

      const mockSnippet = {
        id: 'snippet-1',
        ...snippetData,
        uploadedAt: new Date(),
      };

      mockPrisma.snippet.create.mockResolvedValue(mockSnippet);

      const result = await storage.createSnippet(snippetData);

      expect(result).toEqual(mockSnippet);
      expect(mockPrisma.snippet.create).toHaveBeenCalledWith({
        data: expect.objectContaining({
          title: snippetData.title,
          content: snippetData.content,
        }),
      });
    });

    it('should create a snippet with optional fields', async () => {
      const snippetData = {
        title: 'Test Snippet',
        content: 'SELECT * FROM users',
        fileName: 'test.sql',
        fileSize: 1024,
        sqlDialect: 'postgresql',
        purpose: 'User query',
        complexity: 'medium',
      };

      const mockSnippet = {
        id: 'snippet-1',
        ...snippetData,
        uploadedAt: new Date(),
      };

      mockPrisma.snippet.create.mockResolvedValue(mockSnippet);

      const result = await storage.createSnippet(snippetData);

      expect(result).toEqual(mockSnippet);
      // Verify snippet was created with the provided data plus defaults
      expect(mockPrisma.snippet.create).toHaveBeenCalledWith({
        data: expect.objectContaining({
          title: snippetData.title,
          content: snippetData.content,
          fileName: snippetData.fileName,
          fileSize: snippetData.fileSize,
          sqlDialect: snippetData.sqlDialect,
        }),
      });
    });

    it('should handle creation errors', async () => {
      const snippetData = {
        title: 'Test Snippet',
        content: 'SELECT * FROM users',
      };

      mockPrisma.snippet.create.mockRejectedValue(new Error('Database error'));

      await expect(storage.createSnippet(snippetData)).rejects.toThrow('Failed to create snippet');
    });
  });

  describe('getSnippet', () => {
    it('should retrieve a snippet by id', async () => {
      const mockSnippet = {
        id: 'snippet-1',
        title: 'Test Snippet',
        content: 'SELECT * FROM users',
        uploadedAt: new Date(),
      };

      mockPrisma.snippet.findUnique.mockResolvedValue(mockSnippet);

      const result = await storage.getSnippet('snippet-1');

      expect(result).toEqual(mockSnippet);
      expect(mockPrisma.snippet.findUnique).toHaveBeenCalledWith({
        where: { id: 'snippet-1' },
        include: expect.any(Object),
      });
    });

    it('should return null for non-existent snippet', async () => {
      mockPrisma.snippet.findUnique.mockResolvedValue(null);

      const result = await storage.getSnippet('non-existent');

      expect(result).toBeNull();
    });
  });

  describe('searchSnippets', () => {
    it('should search snippets by term', async () => {
      const mockSnippets = [
        { id: '1', title: 'User Query', content: 'SELECT * FROM users' },
        { id: '2', title: 'User Update', content: 'UPDATE users SET name = ?' },
      ];

      mockPrisma.snippet.findMany.mockResolvedValue(mockSnippets);

      const result = await storage.searchSnippets({ searchTerm: 'user' });

      expect(result).toEqual(mockSnippets);
      expect(mockPrisma.snippet.findMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({
            OR: expect.any(Array),
          }),
        })
      );
    });

    it('should filter by category', async () => {
      const mockSnippets = [
        { id: '1', title: 'Query', content: 'SELECT * FROM users' },
      ];

      mockPrisma.snippet.findMany.mockResolvedValue(mockSnippets);

      await storage.searchSnippets({ category: 'queries' });

      expect(mockPrisma.snippet.findMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({
            categories: expect.any(Object),
          }),
        })
      );
    });

    it('should filter by complexity', async () => {
      const mockSnippets = [
        { id: '1', title: 'Simple Query', content: 'SELECT * FROM users', complexity: 'low' },
      ];

      mockPrisma.snippet.findMany.mockResolvedValue(mockSnippets);

      await storage.searchSnippets({ complexity: 'low' });

      expect(mockPrisma.snippet.findMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({
            complexity: 'low',
          }),
        })
      );
    });
  });

  describe('createCategory', () => {
    it('should create a category', async () => {
      const categoryData = {
        name: 'Queries',
        description: 'SELECT queries',
        color: '#3B82F6',
        icon: 'search',
      };

      const mockCategory = {
        id: 'cat-1',
        ...categoryData,
        createdAt: new Date(),
      };

      mockPrisma.category.create.mockResolvedValue(mockCategory);

      const result = await storage.createCategory(categoryData);

      expect(result).toEqual(mockCategory);
      expect(mockPrisma.category.create).toHaveBeenCalledWith({
        data: categoryData,
      });
    });

    it('should use default color and icon if not provided', async () => {
      const categoryData = {
        name: 'Queries',
      };

      const mockCategory = {
        id: 'cat-1',
        name: 'Queries',
        color: '#3B82F6',
        icon: 'code',
        createdAt: new Date(),
      };

      mockPrisma.category.create.mockResolvedValue(mockCategory);

      await storage.createCategory(categoryData);

      expect(mockPrisma.category.create).toHaveBeenCalledWith({
        data: expect.objectContaining({
          color: '#3B82F6',
          icon: 'code',
        }),
      });
    });
  });

  describe('createTag', () => {
    it('should create a tag', async () => {
      const tagData = {
        name: 'postgresql',
        description: 'PostgreSQL queries',
        color: '#10B981',
      };

      const mockTag = {
        id: 'tag-1',
        ...tagData,
        createdAt: new Date(),
      };

      mockPrisma.tag.create.mockResolvedValue(mockTag);

      const result = await storage.createTag(tagData);

      expect(result).toEqual(mockTag);
      expect(mockPrisma.tag.create).toHaveBeenCalledWith({
        data: tagData,
      });
    });
  });

  describe('addSnippetCategory', () => {
    it('should link snippet to category', async () => {
      mockPrisma.snippetCategory.create.mockResolvedValue({});

      await storage.addSnippetCategory('snippet-1', 'cat-1');

      expect(mockPrisma.snippetCategory.create).toHaveBeenCalledWith({
        data: {
          snippetId: 'snippet-1',
          categoryId: 'cat-1',
        },
      });
    });

    it('should ignore duplicate errors', async () => {
      const duplicateError = new Error('Duplicate');
      (duplicateError as any).code = 'P2002';

      mockPrisma.snippetCategory.create.mockRejectedValue(duplicateError);

      await expect(storage.addSnippetCategory('snippet-1', 'cat-1')).resolves.not.toThrow();
    });

    it('should throw on other errors', async () => {
      mockPrisma.snippetCategory.create.mockRejectedValue(new Error('Database error'));

      await expect(storage.addSnippetCategory('snippet-1', 'cat-1')).rejects.toThrow();
    });
  });

  describe('exportData', () => {
    it('should export all data as JSON', async () => {
      const mockSnippets = [{ id: '1', title: 'Test' }];
      const mockCategories = [{ id: 'cat-1', name: 'Queries' }];
      const mockTags = [{ id: 'tag-1', name: 'postgresql' }];

      mockPrisma.snippet.findMany.mockResolvedValue(mockSnippets);
      mockPrisma.category.findMany.mockResolvedValue(mockCategories);
      mockPrisma.tag.findMany.mockResolvedValue(mockTags);
      mockPrisma.configuration.findMany.mockResolvedValue([]);

      const result = await storage.exportData();

      expect(result).toHaveProperty('snippets', mockSnippets);
      expect(result).toHaveProperty('categories', mockCategories);
      expect(result).toHaveProperty('tags', mockTags);
      expect(result).toHaveProperty('exportedAt');
    });
  });
});
