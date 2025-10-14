

import { notFound } from 'next/navigation'
import DashboardHeader from '@/components/dashboard-header'
import SnippetView from '@/components/snippet-view'
import { prisma } from '@/lib/db'

async function getSnippet(id: string) {
  try {
    // Increment view count
    await prisma.snippet.update({
      where: { id },
      data: { 
        viewCount: { increment: 1 },
        lastViewed: new Date()
      }
    })

    // Get snippet with relations
    const snippet = await prisma.snippet.findUnique({
      where: { id },
      include: {
        categories: {
          include: {
            category: true
          }
        },
        tags: {
          include: {
            tag: true
          }
        }
      }
    })

    return snippet
  } catch (error) {
    console.error('Error fetching snippet:', error)
    return null
  }
}

export default async function SnippetPage({ params }: { params: Promise<{ id: string }> }) {
  const resolvedParams = await params
  const snippet = await getSnippet(resolvedParams.id)

  if (!snippet) {
    notFound()
  }

  return (
    <div className="min-h-screen">
      <DashboardHeader />
      
      <div className="bg-gradient-to-br from-slate-50 to-blue-50 dark:from-slate-950 dark:to-blue-950 min-h-screen">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
          <SnippetView snippet={snippet} />
        </div>
      </div>
    </div>
  )
}

