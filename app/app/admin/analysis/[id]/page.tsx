'use client'

import { useEffect, useState } from 'react'
import { useParams } from 'next/navigation'

interface AnalysisSession {
  id: string
  status: string
  progress: number
  results: any
  error?: string
  createdAt: string
}

export default function AnalysisSessionPage() {
  const params = useParams()
  const id = params.id as string
  const [session, setSession] = useState<AnalysisSession | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    if (id) {
      const fetchSession = async () => {
        try {
          setLoading(true)
          const res = await fetch(`/api/analysis-session/${id}`)
          if (!res.ok) {
            throw new Error('Failed to fetch analysis session')
          }
          const data = await res.json()
          setSession(data)
        } catch (err: any) {
          setError(err.message)
        } finally {
          setLoading(false)
        }
      }
      fetchSession()
    }
  }, [id])

  if (loading) {
    return <div className="p-4">Loading...</div>
  }

  if (error) {
    return <div className="p-4 text-red-500">Error: {error}</div>
  }

  if (!session) {
    return <div className="p-4">No session found.</div>
  }

  return (
    <div className="container mx-auto p-4">
      <h1 className="text-2xl font-bold mb-4">Analysis Session: {session.id}</h1>
      <div className="space-y-2">
        <p><strong>Status:</strong> {session.status}</p>
        <p><strong>Progress:</strong> {session.progress}%</p>
        <p><strong>Created At:</strong> {new Date(session.createdAt).toLocaleString()}</p>
        {session.error && <p className="text-red-500"><strong>Error:</strong> {session.error}</p>}
      </div>

      <div className="mt-6">
        <h2 className="text-xl font-semibold">Raw AI Output</h2>
        <pre className="bg-gray-100 p-4 rounded-md mt-2 overflow-auto text-sm">
          {JSON.stringify(session.results, null, 2)}
        </pre>
      </div>
    </div>
  )
}
