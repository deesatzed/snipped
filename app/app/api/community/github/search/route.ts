

import { NextRequest, NextResponse } from 'next/server'
import { CommunityService } from '@/lib/community-service'

export async function GET(request: NextRequest) {
  try {
    const searchParams = request.nextUrl.searchParams
    const query = searchParams.get('q') || 'sql'
    const language = searchParams.get('language') || 'sql'
    
    const githubToken = process.env.GITHUB_TOKEN
    
    if (!githubToken) {
      // Return mock data if no GitHub token
      return NextResponse.json([
        {
          id: 'mock-repo-1',
          name: 'awesome-sql-snippets',
          description: 'A collection of useful SQL snippets and patterns',
          url: 'https://github.com/awesome-sql/snippets',
          sqlFiles: [
            {
              path: 'snippets/window-functions.sql',
              content: 'SELECT ROW_NUMBER() OVER (ORDER BY salary DESC) FROM employees',
              sha: 'abc123',
              size: 1024,
              lastModified: new Date()
            }
          ]
        }
      ])
    }
    
    const communityService = new CommunityService(githubToken)
    const repositories = await communityService.searchGitHubSQLSnippets(query, language)
    
    return NextResponse.json(repositories)
  } catch (error) {
    console.error('Error searching GitHub:', error)
    return NextResponse.json({ error: 'GitHub search failed' }, { status: 500 })
  }
}

