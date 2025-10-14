'use client';

import { Badge } from '@/components/ui/badge';

interface AdminSnippetRowProps {
  snippet: any;
}

export default function AdminSnippetRow({ snippet }: AdminSnippetRowProps) {
  return (
    <div className="flex items-center justify-between p-4 border-b">
      <div>
        <h4 className="font-medium">{snippet.title}</h4>
        <p className="text-sm text-gray-500">ID: {snippet.id}</p>
      </div>
      <Badge>{snippet.analysisStatus}</Badge>
    </div>
  );
}
