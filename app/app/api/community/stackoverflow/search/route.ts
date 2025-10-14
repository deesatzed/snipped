

import { NextRequest, NextResponse } from 'next/server'
import { CommunityService } from '@/lib/community-service'

export async function GET(request: NextRequest) {
  try {
    const searchParams = request.nextUrl.searchParams
    const tagsParam = searchParams.get('tags')
    const tags = tagsParam ? tagsParam.split(',') : ['sql', 'tsql']
    
    const communityService = new CommunityService()
    const questions = await communityService.searchStackOverflowQuestions(tags)
    
    return NextResponse.json(questions)
  } catch (error) {
    console.error('Error searching Stack Overflow:', error)
    return NextResponse.json({ error: 'Stack Overflow search failed' }, { status: 500 })
  }
}

