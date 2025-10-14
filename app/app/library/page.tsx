

import { Suspense } from 'react'
import DashboardHeader from '@/components/dashboard-header'
import SnippetLibrary from '@/components/snippet-library'

export default function LibraryPage() {
  return (
    <div className="min-h-screen">
      <DashboardHeader />
      
      <div className="bg-gradient-to-br from-slate-50 to-blue-50 dark:from-slate-950 dark:to-blue-950 min-h-screen">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
          <div className="mb-8">
            <h1 className="text-3xl font-bold text-gray-900 dark:text-white mb-4">
              Snippet Library
            </h1>
            <p className="text-lg text-gray-600 dark:text-gray-300">
              Browse, search, and manage your SQL snippet collection
            </p>
          </div>
          
          <Suspense fallback={<div className="animate-pulse">Loading library...</div>}>
            <SnippetLibrary />
          </Suspense>
        </div>
      </div>
    </div>
  )
}

