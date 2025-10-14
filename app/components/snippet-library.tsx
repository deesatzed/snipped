'use client';

import { useState } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Badge } from '@/components/ui/badge';

export default function SnippetLibrary() {
  const [search, setSearch] = useState('');

  return (
    <div className="p-6">
      <div className="mb-6">
        <Input
          placeholder="Search snippets..."
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          className="max-w-md"
        />
      </div>

      <div className="grid gap-4">
        <Card className="p-4">
          <div className="flex items-start justify-between">
            <div>
              <h3 className="font-semibold text-lg">No snippets yet</h3>
              <p className="text-sm text-gray-500 mt-1">
                Upload SQL files to get started
              </p>
            </div>
            <Badge>Pending</Badge>
          </div>
        </Card>
      </div>
    </div>
  );
}
