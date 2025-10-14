'use client';

import { Card } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';

export default function CommunityHub() {
  return (
    <div className="p-6">
      <div className="grid gap-4">
        <Card className="p-6">
          <h3 className="font-semibold text-lg mb-2">Community Features</h3>
          <p className="text-sm text-gray-500">
            Community features are coming soon. Share and discover SQL snippets with other users.
          </p>
          <div className="mt-4 flex gap-2">
            <Badge variant="outline">Coming Soon</Badge>
          </div>
        </Card>
      </div>
    </div>
  );
}
