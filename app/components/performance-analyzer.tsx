'use client';

import { Card } from '@/components/ui/card';

interface PerformanceAnalyzerProps {
  snippetId?: string;
  sqlContent?: string;
}

export default function PerformanceAnalyzer({ snippetId, sqlContent }: PerformanceAnalyzerProps) {
  return (
    <Card className="p-6">
      <h3 className="font-semibold text-lg mb-4">Performance Analysis</h3>
      <p className="text-sm text-gray-500">
        Performance analysis features coming soon. Analyze SQL query performance and optimization opportunities.
      </p>
      {snippetId && <p className="text-xs text-gray-400 mt-2">Snippet ID: {snippetId}</p>}
      {sqlContent && <p className="text-xs text-gray-400 mt-2">Analyzing {sqlContent.length} characters</p>}
    </Card>
  );
}
