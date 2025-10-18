'use client';

import { useState, useEffect } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';

interface Snippet {
  id: string;
  title: string;
  content: string;
  fileName?: string;
  analysisStatus: string;
  complexity?: string;
  uploadedAt: string;
  aiAnalysis?: {
    auto_tags?: string[];
  };
}

export default function SnippetLibrary() {
  const [search, setSearch] = useState('');
  const [snippets, setSnippets] = useState<Snippet[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [total, setTotal] = useState(0);

  useEffect(() => {
    fetchSnippets();
  }, []);

  const fetchSnippets = async () => {
    try {
      setIsLoading(true);
      setError(null);
      const response = await fetch('/api/snippets?limit=50');
      
      if (!response.ok) {
        throw new Error('Failed to fetch snippets');
      }
      
      const data = await response.json();
      setSnippets(data.snippets || []);
      setTotal(data.total || 0);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unknown error');
      console.error('Error fetching snippets:', err);
    } finally {
      setIsLoading(false);
    }
  };

  const handleSearch = async () => {
    if (!search.trim()) {
      fetchSnippets();
      return;
    }

    try {
      setIsLoading(true);
      setError(null);
      const response = await fetch(`/api/snippets?searchTerm=${encodeURIComponent(search)}`);
      
      if (!response.ok) {
        throw new Error('Search failed');
      }
      
      const data = await response.json();
      setSnippets(data.snippets || []);
      setTotal(data.total || 0);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Search failed');
    } finally {
      setIsLoading(false);
    }
  };

  const copyToClipboard = (content: string) => {
    navigator.clipboard.writeText(content);
    alert('✅ Copied to clipboard!');
  };

  if (isLoading) {
    return (
      <div className="p-6">
        <div className="text-center py-12">
          <div className="animate-spin inline-block w-8 h-8 border-4 border-blue-600 border-t-transparent rounded-full"></div>
          <p className="mt-4 text-gray-600">Loading snippets...</p>
        </div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="p-6">
        <Card className="p-6 bg-red-50 border-red-200">
          <h3 className="font-semibold text-red-800">Error</h3>
          <p className="text-red-600 mt-2">{error}</p>
          <Button onClick={fetchSnippets} className="mt-4">
            Try Again
          </Button>
        </Card>
      </div>
    );
  }

  const filteredSnippets = search
    ? snippets.filter(s =>
        s.title.toLowerCase().includes(search.toLowerCase()) ||
        s.content.toLowerCase().includes(search.toLowerCase())
      )
    : snippets;

  return (
    <div className="p-6">
      <div className="mb-6 flex gap-2">
        <Input
          placeholder="Search snippets..."
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          onKeyDown={(e) => e.key === 'Enter' && handleSearch()}
          className="flex-1 max-w-md"
        />
        <Button onClick={handleSearch}>Search</Button>
        {search && (
          <Button variant="outline" onClick={() => { setSearch(''); fetchSnippets(); }}>
            Clear
          </Button>
        )}
      </div>

      <div className="mb-4 text-sm text-gray-600">
        Showing {filteredSnippets.length} of {total} snippets
      </div>

      {filteredSnippets.length === 0 ? (
        <Card className="p-6">
          <div className="text-center">
            <h3 className="font-semibold text-lg">No snippets found</h3>
            <p className="text-sm text-gray-500 mt-1">
              {total === 0 ? 'Upload SQL files to get started' : 'Try a different search term'}
            </p>
          </div>
        </Card>
      ) : (
        <div className="grid gap-4">
          {filteredSnippets.map((snippet) => (
            <Card key={snippet.id} className="p-4 hover:shadow-lg transition-shadow">
              <div className="flex items-start justify-between mb-3">
                <div className="flex-1">
                  <h3 className="font-semibold text-lg">{snippet.title}</h3>
                  {snippet.fileName && (
                    <p className="text-xs text-gray-500 mt-1">From: {snippet.fileName}</p>
                  )}
                </div>
                <div className="flex gap-2">
                  <Badge variant={snippet.analysisStatus === 'completed' ? 'default' : 'secondary'}>
                    {snippet.analysisStatus}
                  </Badge>
                  {snippet.complexity && (
                    <Badge variant="outline">{snippet.complexity}</Badge>
                  )}
                </div>
              </div>

              <pre className="text-sm bg-gray-100 p-3 rounded overflow-x-auto max-h-32 mb-3">
                <code>{snippet.content.substring(0, 200)}{snippet.content.length > 200 ? '...' : ''}</code>
              </pre>

              {snippet.aiAnalysis?.auto_tags && snippet.aiAnalysis.auto_tags.length > 0 && (
                <div className="flex flex-wrap gap-1 mb-3">
                  {snippet.aiAnalysis.auto_tags.slice(0, 8).map((tag, idx) => (
                    <span
                      key={idx}
                      className="text-xs px-2 py-1 bg-blue-100 text-blue-700 rounded-full"
                    >
                      {tag}
                    </span>
                  ))}
                  {snippet.aiAnalysis.auto_tags.length > 8 && (
                    <span className="text-xs px-2 py-1 bg-gray-100 text-gray-600 rounded-full">
                      +{snippet.aiAnalysis.auto_tags.length - 8} more
                    </span>
                  )}
                </div>
              )}

              <div className="flex gap-2">
                <Button
                  size="sm"
                  variant="outline"
                  onClick={() => copyToClipboard(snippet.content)}
                >
                  📋 Copy
                </Button>
                <Button
                  size="sm"
                  variant="outline"
                  onClick={() => window.location.href = `/app/snippets/${snippet.id}`}
                >
                  View Details
                </Button>
              </div>
            </Card>
          ))}
        </div>
      )}
    </div>
  );
}
