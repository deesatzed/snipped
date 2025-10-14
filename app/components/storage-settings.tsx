'use client';

import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Download, Upload } from 'lucide-react';

export default function StorageSettings() {
  return (
    <Card className="p-6">
      <h3 className="font-semibold text-lg mb-4">Data Management</h3>
      <div className="space-y-4">
        <div>
          <h4 className="text-sm font-medium mb-2">Export Data</h4>
          <p className="text-sm text-gray-500 mb-3">
            Download all your snippets, categories, and tags as JSON
          </p>
          <Button variant="outline" size="sm">
            <Download className="h-4 w-4 mr-2" />
            Export Data
          </Button>
        </div>

        <div className="border-t pt-4">
          <h4 className="text-sm font-medium mb-2">Import Data</h4>
          <p className="text-sm text-gray-500 mb-3">
            Restore data from a previous export
          </p>
          <Button variant="outline" size="sm">
            <Upload className="h-4 w-4 mr-2" />
            Import Data
          </Button>
        </div>
      </div>
    </Card>
  );
}
