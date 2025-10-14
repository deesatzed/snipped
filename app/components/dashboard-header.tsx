'use client';

import { Database } from 'lucide-react';

interface DashboardHeaderProps {
  title: string;
  description?: string;
}

export default function DashboardHeader({ title, description }: DashboardHeaderProps) {
  return (
    <div className="border-b bg-white">
      <div className="flex h-16 items-center px-6">
        <Database className="h-6 w-6 text-blue-600 mr-3" />
        <div>
          <h1 className="text-2xl font-bold text-gray-900">{title}</h1>
          {description && (
            <p className="text-sm text-gray-500">{description}</p>
          )}
        </div>
      </div>
    </div>
  );
}
