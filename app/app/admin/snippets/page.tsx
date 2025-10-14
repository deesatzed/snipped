import { PrismaClient } from '@prisma/client'
import AdminSnippetRow from '@/components/admin-snippet-row'

export const dynamic = 'force-dynamic'

export default async function AdminSnippetsPage() {
  const prisma = new PrismaClient()
  const snippets = await prisma.snippet.findMany({
    orderBy: { uploadedAt: 'desc' },
    select: { id: true, title: true, fileName: true, analysisStatus: true, uploadedAt: true }
  })

  return (
    <div className="space-y-4">
      <h1 className="text-xl font-semibold">Admin • Snippets</h1>
      <div className="text-sm text-gray-500">{snippets.length} total</div>
      <div className="divide-y divide-gray-200 dark:divide-gray-800 rounded-md border border-gray-200 dark:border-gray-800">
        {snippets.map(s => (
          <AdminSnippetRow key={s.id} snippet={s} />
        ))}
      </div>
    </div>
  )
}

