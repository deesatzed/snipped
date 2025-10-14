
import { NextResponse } from 'next/server'
import { getStorageManager } from '@/lib/storage'

export const dynamic = 'force-dynamic'

export async function GET() {
  try {
    const storage = await getStorageManager()
    const categories = await storage.getCategories()

    return NextResponse.json(categories)
  } catch (error) {
    console.error('Failed to fetch categories:', error)
    return NextResponse.json(
      { error: 'Failed to fetch categories' },
      { status: 500 }
    )
  }
}

export async function POST(request: Request) {
  try {
    const { name, description, color, icon } = await request.json()

    if (!name) {
      return NextResponse.json(
        { error: 'Category name is required' },
        { status: 400 }
      )
    }

    const storage = await getStorageManager()
    const category = await storage.createCategory({
      name,
      description: description || '',
      color: color || '#8B5CF6',
      icon: icon || 'Tag',
      isSystem: false
    })

    return NextResponse.json(category)
  } catch (error) {
    console.error('Failed to create category:', error)
    return NextResponse.json(
      { error: 'Failed to create category' },
      { status: 500 }
    )
  }
}
