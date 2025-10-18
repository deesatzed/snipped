# Mitigation Plan: UX/Functionality Gaps

## 🚨 Issue Summary

Application marked "complete" but has **critical gaps**:
- ❌ File upload not connected
- ❌ Search not implemented
- ❌ Snippets not displayed
- ❌ No error handling
- ❌ No navigation menu
- ❌ No loading states

---

## 📋 Issues by Priority

### Critical (Week 1)
1. **File Upload Processing** - Upload button does nothing
2. **Display Snippets** - Library shows "No snippets yet"
3. **Search Functionality** - Search tab incomplete
4. **Main Navigation** - No way to navigate pages
5. **Error Handling** - No feedback on failures
6. **Loading States** - No progress indicators

### High Priority (Week 2)
7. **Filtering & Sorting** - Not implemented
8. **Snippet Details** - No details modal
9. **Copy/Export** - No code actions
10. **Pagination** - No page navigation
11. **Accessibility** - Missing ARIA labels
12. **Breadcrumbs** - No navigation trail

---

## 🔧 Phase 1: Critical Fixes (Week 1)

### 1.1 File Upload Integration

**File**: `app/components/upload-interface.tsx`

```typescript
'use client';
import { useState } from 'react';

export default function UploadInterface() {
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleUpload = async (files: FileList) => {
    setIsLoading(true);
    setError(null);

    try {
      const formData = new FormData();
      Array.from(files).forEach(f => formData.append('files', f));

      const res = await fetch('/api/upload', {
        method: 'POST',
        body: formData,
      });

      if (!res.ok) throw new Error('Upload failed');
      const data = await res.json();
      alert(`✅ Processed ${data.snippets_count} snippets`);
      window.location.reload();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unknown error');
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <div className="space-y-6">
      {error && <div className="bg-red-100 text-red-700 p-4 rounded">{error}</div>}
      
      <div
        onDrop={(e) => {
          e.preventDefault();
          handleUpload(e.dataTransfer.files);
        }}
        onDragOver={(e) => e.preventDefault()}
        className="border-2 border-dashed rounded-lg p-12 text-center"
      >
        <p className="text-lg font-medium">Drag files or click to browse</p>
        <input
          type="file"
          id="file-input"
          multiple
          accept=".sql,.py,.js,.ts,.txt"
          onChange={(e) => e.target.files && handleUpload(e.target.files)}
          className="hidden"
        />
        <button
          onClick={() => document.getElementById('file-input')?.click()}
          disabled={isLoading}
          className="mt-4 px-4 py-2 bg-blue-600 text-white rounded"
        >
          {isLoading ? '⏳ Processing...' : '📤 Browse Files'}
        </button>
      </div>
    </div>
  );
}
```

**API**: `app/app/api/upload/route.ts`

```typescript
import { NextRequest, NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';

export async function POST(request: NextRequest) {
  try {
    const formData = await request.formData();
    const files = formData.getAll('files') as File[];

    // Call agent service
    const agentRes = await fetch('http://agent-service:8000/process-document', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ document_path: `/uploads/${files[0].name}` }),
    });

    const agentData = await agentRes.json();

    // Load to database
    for (const snippet of agentData.snippets) {
      await prisma.snippet.create({
        data: {
          code: snippet.original_code,
          language: snippet.language,
          category: snippet.category,
          tags: snippet.tags,
          explanation: snippet.explanation,
          sourceFile: snippet.source_file,
          hash: snippet.hash,
          isValid: snippet.is_valid,
          status: snippet.status,
          confidence: snippet.confidence,
        },
      });
    }

    return NextResponse.json({
      success: true,
      snippets_count: agentData.snippets.length,
    });
  } catch (error) {
    return NextResponse.json({ error: 'Upload failed' }, { status: 500 });
  }
}
```

**Timeline**: 4 hours

---

### 1.2 Display Snippets from Database

**File**: `app/components/snippet-library.tsx`

```typescript
'use client';
import { useState, useEffect } from 'react';

export default function SnippetLibrary() {
  const [snippets, setSnippets] = useState<any[]>([]);
  const [isLoading, setIsLoading] = useState(true);

  useEffect(() => {
    fetch('/api/snippets')
      .then(r => r.json())
      .then(d => setSnippets(d.snippets))
      .finally(() => setIsLoading(false));
  }, []);

  if (isLoading) return <div>⏳ Loading...</div>;
  if (!snippets.length) return <div>No snippets yet</div>;

  return (
    <div className="grid gap-4">
      {snippets.map((s) => (
        <div key={s.id} className="border rounded-lg p-4">
          <code className="text-sm bg-gray-100 p-2 rounded block mb-2">
            {s.code.substring(0, 100)}...
          </code>
          <p className="text-sm text-gray-600 mb-2">{s.explanation}</p>
          <div className="flex gap-2">
            <span className="badge">{s.category}</span>
            <span className="badge">{s.status}</span>
            <span className="badge">{(s.confidence * 100).toFixed(0)}%</span>
          </div>
          <button
            onClick={() => navigator.clipboard.writeText(s.code)}
            className="mt-2 px-3 py-1 bg-blue-600 text-white rounded text-sm"
          >
            📋 Copy
          </button>
        </div>
      ))}
    </div>
  );
}
```

**API**: `app/app/api/snippets/route.ts`

```typescript
import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';

export async function GET(request: Request) {
  try {
    const { searchParams } = new URL(request.url);
    const category = searchParams.get('category');
    const status = searchParams.get('status');

    const where: any = {};
    if (category) where.category = category;
    if (status) where.status = status;

    const snippets = await prisma.snippet.findMany({
      where,
      orderBy: { createdAt: 'desc' },
      take: 100,
    });

    return NextResponse.json({ snippets, total: snippets.length });
  } catch (error) {
    return NextResponse.json({ error: 'Failed' }, { status: 500 });
  }
}
```

**Timeline**: 3 hours

---

### 1.3 Search Implementation

**File**: `app/components/search-section.tsx`

```typescript
'use client';
import { useState } from 'react';

export default function SearchSection() {
  const [query, setQuery] = useState('');
  const [results, setResults] = useState<any[]>([]);
  const [isLoading, setIsLoading] = useState(false);

  const handleSearch = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!query.trim()) return;

    setIsLoading(true);
    try {
      const res = await fetch(`/api/snippets/search?q=${encodeURIComponent(query)}`);
      const data = await res.json();
      setResults(data.snippets);
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <div className="space-y-6">
      <form onSubmit={handleSearch} className="flex gap-2">
        <input
          type="text"
          placeholder="Search snippets..."
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          className="flex-1 border rounded px-3 py-2"
        />
        <button
          type="submit"
          disabled={isLoading}
          className="px-4 py-2 bg-blue-600 text-white rounded"
        >
          {isLoading ? '⏳' : '🔍'} Search
        </button>
      </form>

      <div className="grid gap-4">
        {results.map((r) => (
          <div key={r.id} className="border rounded-lg p-4">
            <code className="text-sm bg-gray-100 p-2 rounded block mb-2">
              {r.code.substring(0, 100)}...
            </code>
            <p className="text-sm text-gray-600">{r.explanation}</p>
          </div>
        ))}
      </div>
    </div>
  );
}
```

**API**: `app/app/api/snippets/search/route.ts`

```typescript
import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';

export async function GET(request: Request) {
  try {
    const { searchParams } = new URL(request.url);
    const q = searchParams.get('q');

    if (!q) return NextResponse.json({ error: 'Query required' }, { status: 400 });

    const snippets = await prisma.snippet.findMany({
      where: {
        OR: [
          { code: { contains: q, mode: 'insensitive' } },
          { explanation: { contains: q, mode: 'insensitive' } },
          { category: { contains: q, mode: 'insensitive' } },
        ],
      },
      take: 50,
    });

    return NextResponse.json({ snippets });
  } catch (error) {
    return NextResponse.json({ error: 'Search failed' }, { status: 500 });
  }
}
```

**Timeline**: 3 hours

---

### 1.4 Main Navigation Menu

**File**: `app/components/main-nav.tsx`

```typescript
'use client';
import Link from 'next/link';
import { usePathname } from 'next/navigation';

const navItems = [
  { href: '/', label: 'Home' },
  { href: '/upload', label: 'Upload' },
  { href: '/library', label: 'Library' },
  { href: '/categories', label: 'Categories' },
  { href: '/analytics', label: 'Analytics' },
  { href: '/settings', label: 'Settings' },
];

export default function MainNav() {
  const pathname = usePathname();

  return (
    <nav className="bg-white border-b">
      <div className="max-w-7xl mx-auto px-4 flex h-16 items-center justify-between">
        <Link href="/" className="font-bold text-lg">
          🍪 Snipperdoodle
        </Link>

        <div className="flex gap-1">
          {navItems.map(({ href, label }) => (
            <Link
              key={href}
              href={href}
              className={`px-3 py-2 rounded text-sm font-medium ${
                pathname === href
                  ? 'bg-blue-100 text-blue-700'
                  : 'text-gray-600 hover:bg-gray-50'
              }`}
            >
              {label}
            </Link>
          ))}
        </div>
      </div>
    </nav>
  );
}
```

**Timeline**: 2 hours

---

## 📊 Implementation Timeline

| Phase | Tasks | Hours | Week |
|-------|-------|-------|------|
| 1.1 | Upload integration | 4 | 1 |
| 1.2 | Display snippets | 3 | 1 |
| 1.3 | Search | 3 | 1 |
| 1.4 | Navigation | 2 | 1 |
| 2.1 | Filtering | 3 | 2 |
| 2.2 | Details modal | 3 | 2 |
| 2.3 | Accessibility | 4 | 2 |
| Testing | QA & fixes | 4 | 2 |
| **Total** | | **26 hours** | **2 weeks** |

---

## ✅ Acceptance Criteria

### Phase 1 (Critical)
- [ ] Upload processes files end-to-end
- [ ] Snippets display in library
- [ ] Search returns correct results
- [ ] Navigation menu works
- [ ] Error messages display
- [ ] Loading states show

### Phase 2 (Enhancement)
- [ ] Filtering works correctly
- [ ] Details modal opens/closes
- [ ] Copy button works
- [ ] Export functionality works
- [ ] Pagination works
- [ ] Accessibility tests pass

### Testing
- [ ] 100% of user flows work
- [ ] No console errors
- [ ] Mobile responsive
- [ ] Keyboard navigation works
- [ ] Screen reader compatible

---

## 🚀 Deployment

### Pre-Deployment
- [ ] All tests pass
- [ ] Code reviewed
- [ ] No console errors
- [ ] Performance acceptable

### Post-Deployment
- [ ] Monitor error logs
- [ ] Track user feedback
- [ ] Measure engagement
- [ ] Plan Phase 3 enhancements

---

**Status**: 🔴 Ready to Start  
**Estimated Completion**: 2 weeks  
**Priority**: Critical
