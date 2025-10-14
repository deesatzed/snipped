# Schema Field Fixes Required

## Fields that DON'T exist in Prisma schema:
- `snippet.description` → Use `snippet.purpose` instead
- `snippet.rawContent` → Use `snippet.content` instead  
- `snippet.version` → Remove (not in schema)
- `snippet.analysisResult` → Use `snippet.aiAnalysis` instead
- `snippet.createdAt` → Use `snippet.uploadedAt` instead
- `snippet.primaryCategory` → Remove (use relations instead)
- `snippet.secondaryCategory` → Remove (use relations instead)
- `snippet.canonicalContent` → Remove (not in schema)
- `snippet.contentHash` → Remove (not in schema)

## Files to fix:
1. ✅ `/app/api/query-usecase/route.ts` - FIXED (description → purpose, createdAt → uploadedAt)
2. ✅ `/app/api/snippets/[id]/analysis/route.ts` - FIXED (analysisResult → aiAnalysis)
3. `/app/api/snippets/[id]/deprecate/route.ts` - Remove version field
4. `/app/api/snippets/reanalyze/route.ts` - Fix createdAt → uploadedAt
5. `/app/api/normalize/apply/route.ts` - Remove rawContent, canonicalContent, contentHash
6. `/app/api/analyze/route.ts` - Fix analysisResult → aiAnalysis, remove primaryCategory/secondaryCategory

## Storage Manager Methods Missing:
- `createCategory()` - Need to add
- `addSnippetCategory()` - Need to add
- `addSnippetTag()` - Need to add

## UI Components Missing (stub needed):
- All `/components/ui/*` files
- `/components/dashboard-header.tsx`
- `/components/snippet-library.tsx`
- `/components/community-hub.tsx`
- `/components/storage-settings.tsx`
