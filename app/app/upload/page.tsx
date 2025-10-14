

import DashboardHeader from '@/components/dashboard-header'
import UploadInterface from '@/components/upload-interface'

export default function UploadPage() {
  return (
    <div className="min-h-screen">
      <DashboardHeader />
      
      <div className="bg-gradient-to-br from-slate-50 to-blue-50 dark:from-slate-950 dark:to-blue-950 min-h-screen">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
          <div className="mb-8 text-center">
            <h1 className="text-3xl font-bold text-gray-900 dark:text-white mb-4">
              Upload SQL Snippets
            </h1>
            <p className="text-lg text-gray-600 dark:text-gray-300 max-w-2xl mx-auto">
              Upload your SQL files and let our AI automatically categorize and organize them into your snippet library.
            </p>
          </div>
          
          <UploadInterface />
        </div>
      </div>
    </div>
  )
}

