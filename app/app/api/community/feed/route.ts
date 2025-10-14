

import { NextRequest, NextResponse } from 'next/server'
import { CommunityService } from '@/lib/community-service'

export async function GET(request: NextRequest) {
  try {
    // In a real implementation, you'd get these from environment variables or user settings
    const githubToken = process.env.GITHUB_TOKEN
    const stackOverflowKey = process.env.STACKOVERFLOW_API_KEY
    
    const communityService = new CommunityService(githubToken, stackOverflowKey)
    const feed = await communityService.getCommunityFeed()
    
    return NextResponse.json(feed)
  } catch (error) {
    console.error('Error fetching community feed:', error)
    
    // Return mock data for now
    const mockFeed = [
      {
        id: 'mock-1',
        platform: 'github',
        title: 'Advanced T-SQL Window Functions',
        description: 'A comprehensive collection of window function examples for complex analytical queries.',
        author: 'sql-expert',
        url: 'https://github.com/sql-expert/advanced-tsql',
        tags: ['tsql', 'window-functions', 'analytics'],
        score: 142,
        createdAt: new Date('2024-01-15'),
        content: 'SELECT ROW_NUMBER() OVER (PARTITION BY department ORDER BY salary DESC) as rn FROM employees'
      },
      {
        id: 'mock-2',
        platform: 'stackoverflow',
        title: 'How to optimize nested subqueries in SQL Server?',
        description: 'Performance tips for converting nested subqueries to more efficient alternatives.',
        author: 'database-guru',
        url: 'https://stackoverflow.com/questions/12345',
        tags: ['sql-server', 'performance', 'optimization'],
        score: 89,
        createdAt: new Date('2024-01-14'),
        content: 'Consider using CTEs or window functions instead of nested subqueries'
      },
      {
        id: 'mock-3',
        platform: 'reddit',
        title: 'Best practices for stored procedure development',
        description: 'Discussion about modern stored procedure patterns and anti-patterns.',
        author: 'tsql-dev',
        url: 'https://reddit.com/r/SQL/comments/abc123',
        tags: ['stored-procedures', 'best-practices', 'tsql'],
        score: 67,
        createdAt: new Date('2024-01-13'),
        content: 'Always use parameterized procedures and avoid dynamic SQL when possible'
      },
      {
        id: 'mock-4',
        platform: 'github',
        title: 'Database Migration Scripts Collection',
        description: 'Production-ready migration scripts for common database changes.',
        author: 'devops-sql',
        url: 'https://github.com/devops-sql/migrations',
        tags: ['migrations', 'devops', 'sql-server'],
        score: 234,
        createdAt: new Date('2024-01-12'),
        content: 'EXEC sp_rename old_column, new_column, COLUMN'
      },
      {
        id: 'mock-5',
        platform: 'stackoverflow',
        title: 'Common Table Expressions vs Temp Tables performance',
        description: 'Detailed analysis of when to use CTEs vs temporary tables for better performance.',
        author: 'performance-expert',
        url: 'https://stackoverflow.com/questions/67890',
        tags: ['cte', 'temp-tables', 'performance'],
        score: 156,
        createdAt: new Date('2024-01-11'),
        content: 'CTEs are better for readability, temp tables for complex operations'
      }
    ]
    
    return NextResponse.json(mockFeed)
  }
}

