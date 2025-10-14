'use client'

import { useRouter, useSearchParams } from 'next/navigation'
import { useEffect, useState } from 'react'

type Preview = {
  title: string
  preview: { original: string; normalized: string; candidates: any[] }
}

export default function NormalizePage() {
  const params = useSearchParams()
  const router = useRouter()
  const [items, setItems] = useState<Record<string, Preview>>({})
  const [loading, setLoading] = useState(true)
  const ids = (params.get('ids') || '').split(',').filter(Boolean)

  useEffect(() => {
    (async () => {
      if (!ids.length) { setLoading(false); return }
      const res = await fetch('/api/normalize/preview', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ ids }) })
      const json = await res.json()
      setItems(json.results || {})
      setLoading(false)
    })()
  }, [])

  const applyAll = async () => {
    const operationsById: Record<string, { normalized: string; parameterSpec?: any }> = {}
    for (const id of Object.keys(items)) {
      operationsById[id] = { normalized: items[id].preview.normalized, parameterSpec: { candidates: items[id].preview.candidates } }
    }
    const res = await fetch('/api/normalize/apply', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ operationsById }) })
    if (!res.ok) { alert('Failed to apply'); return }
    // After normalization, kick off analysis sequentially
    for (const id of Object.keys(items)) {
      try {
        const r = await fetch('/api/analyze', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ snippetId: id }) })
        const reader = r.body?.getReader(); if (reader) { while (true) { const { done } = await reader.read(); if (done) break } }
      } catch {}
    }
    router.push('/settings')
  }

  if (loading) return <div className="p-6">Preparing normalization…</div>
  if (!ids.length) return <div className="p-6">No snippets to normalize.</div>

  const aiNormalize = async (id: string) => {
    const res = await fetch('/api/normalize/ai', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ ids: [id] }) })
    const json = await res.json()
    if (json?.results?.[id]?.normalized) {
      setItems(prev => ({ ...prev, [id]: { ...prev[id], preview: { ...prev[id].preview, normalized: json.results[id].normalized } } }))
    } else {
      alert('AI normalize did not return a suggestion')
    }
  }

  return (
    <div className="p-6 space-y-6">
      <div className="flex items-center justify-between">
        <h1 className="text-xl font-semibold">Normalization Assistant</h1>
        <button onClick={applyAll} className="px-4 py-2 rounded bg-blue-600 text-white">Apply to all & Analyze</button>
      </div>
      {Object.entries(items).map(([id, data]) => (
        <div key={id} className="border rounded p-4">
          <div className="flex items-center justify-between mb-2">
            <div className="font-medium">{data.title}</div>
            <button onClick={() => aiNormalize(id)} className="px-3 py-1 rounded bg-gray-700 text-white">Normalize with AI</button>
          </div>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4 text-sm">
            <div>
              <div className="text-gray-500 mb-1">Original</div>
              <pre className="bg-gray-50 dark:bg-gray-800 p-2 rounded overflow-auto max-h-64 whitespace-pre-wrap">{data.preview.original}</pre>
            </div>
            <div>
              <div className="text-gray-500 mb-1">Normalized Preview</div>
              <pre className="bg-gray-50 dark:bg-gray-800 p-2 rounded overflow-auto max-h-64 whitespace-pre-wrap">{data.preview.normalized}</pre>
            </div>
          </div>
          {data.preview.candidates?.length ? (
            <div className="mt-2 text-xs text-gray-600">Candidates: {data.preview.candidates.map((c: any) => c.type).join(', ')}</div>
          ) : null}
        </div>
      ))}
    </div>
  )
}
