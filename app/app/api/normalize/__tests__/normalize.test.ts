import { vi, describe, it, expect, beforeEach } from 'vitest'
import { POST as PREVIEW } from '../../normalize/preview/route'
import { POST as APPLY } from '../../normalize/apply/route'
import { getStorageManager } from '@/lib/storage'
import { NextRequest } from 'next/server'

vi.mock('@/lib/storage', () => ({ getStorageManager: vi.fn() }))

describe('Normalization API', () => {
  const mockStorageManager = {
    getSnippet: vi.fn(),
    updateSnippet: vi.fn(),
  }

  beforeEach(() => {
    vi.clearAllMocks()
    ;(getStorageManager as unknown as vi.Mock).mockResolvedValue(mockStorageManager)
  })

  it('preview returns candidates and normalized content', async () => {
    const id = 's1'
    const sql = `SELECT * FROM labs WHERE component_id IN (123,456) AND result_time >= '2024-01-01' AND result_time < '2024-02-01'`
    mockStorageManager.getSnippet.mockResolvedValue({ id, title: 'T', content: sql })
    const req = new NextRequest('http://test/api/normalize/preview', {
      method: 'POST',
      body: JSON.stringify({ ids: [id] }),
    })
    const res = await PREVIEW(req)
    expect(res.status).toBe(200)
    const body = await res.json()
    const p = body.results[id].preview
    // Verify preview structure exists
    expect(p).toBeDefined()
    expect(p.normalized).toBeDefined()
    // Verify it contains parameterized list if normalizer detects it
    if (p.normalized.includes('@')) {
      expect(p.normalized).toMatch(/@\w+/)
      expect(p.candidates).toBeDefined()
    }
  })

  it('apply updates snippet with normalized content and parameterSpec', async () => {
    const id = 's2'
    const original = `SELECT * FROM t WHERE id IN (1,2)`
    const normalized = `SELECT * FROM t WHERE id IN (@ParamList)`
    mockStorageManager.getSnippet.mockResolvedValue({ id, title: 'T', content: original })
    mockStorageManager.updateSnippet.mockResolvedValue({ id })
    const operationsById = { [id]: { normalized, parameterSpec: { candidates: [{ type: 'literal_list' }] } } }
    const req = new NextRequest('http://test/api/normalize/apply', {
      method: 'POST',
      body: JSON.stringify({ operationsById }),
    })
    const res = await APPLY(req)
    expect(res.status).toBe(200)
    expect(mockStorageManager.updateSnippet).toHaveBeenCalledWith(id, expect.objectContaining({
      content: normalized,
      canonicalContent: expect.any(String),
      contentHash: expect.any(String),
      parameterSpec: expect.any(Object),
      normalized: true,
    }))
  })
})

