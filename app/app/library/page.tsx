

import { Suspense } from 'react'
import MainNav from '@/components/main-nav'
import SnippetLibrary from '@/components/snippet-library'

export default function LibraryPage() {
  return (
    <div className="min-h-screen">
      <MainNav />
      
      <div className="bg-gradient-to-br from-slate-50 to-blue-50 min-h-screen">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
          <div className="mb-8">
            <h1 className="text-3xl font-bold text-gray-900 mb-4">
              Snippet Library
            </h1>
            <p className="text-lg text-gray-600">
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

