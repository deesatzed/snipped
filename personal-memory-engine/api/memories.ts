/**
 * Memory API Routes
 * 
 * Handles CRUD operations for personal memories
 * Integrates with AI analysis engine
 */

import { NextRequest, NextResponse } from 'next/server';
import { PrismaClient } from '@prisma/client';
import { MemoryAnalyzer } from '../lib/memory-analyzer';

const prisma = new PrismaClient();
const analyzer = new MemoryAnalyzer();

// Type definitions
interface CreateMemoryRequest {
  title: string;
  content: string;
  sourceType: 'journal' | 'note' | 'transcript' | 'voice-memo' | 'meeting-notes';
  originalDate: string; // ISO date string
  userId?: string;
}

interface UpdateMemoryRequest {
  title?: string;
  content?: string;
  sourceType?: string;
}

interface MemoryQueryParams {
  userId?: string;
  sourceType?: string;
  startDate?: string;
  endDate?: string;
  tags?: string[];
  emotionalTone?: string;
  limit?: number;
  offset?: number;
  sortBy?: 'date' | 'title' | 'significance' | 'complexity';
  sortOrder?: 'asc' | 'desc';
}

/**
 * GET /api/memories
 * Retrieve memories with optional filtering
 */
export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    
    const params: MemoryQueryParams = {
      userId: searchParams.get('userId') || 'default-user',
      sourceType: searchParams.get('sourceType') || undefined,
      startDate: searchParams.get('startDate') || undefined,
      endDate: searchParams.get('endDate') || undefined,
      tags: searchParams.get('tags')?.split(',') || undefined,
      emotionalTone: searchParams.get('emotionalTone') || undefined,
      limit: parseInt(searchParams.get('limit') || '50'),
      offset: parseInt(searchParams.get('offset') || '0'),
      sortBy: (searchParams.get('sortBy') as any) || 'date',
      sortOrder: (searchParams.get('sortOrder') as any) || 'desc',
    };

    // Build query
    const where: any = {
      userId: params.userId,
    };

    if (params.sourceType) {
      where.sourceType = params.sourceType;
    }

    if (params.startDate || params.endDate) {
      where.originalDate = {};
      if (params.startDate) where.originalDate.gte = new Date(params.startDate);
      if (params.endDate) where.originalDate.lte = new Date(params.endDate);
    }

    if (params.emotionalTone) {
      where.emotionalTone = params.emotionalTone;
    }

    if (params.tags && params.tags.length > 0) {
      where.tags = {
        some: {
          tag: {
            name: {
              in: params.tags
            }
          }
        }
      };
    }

    // Execute query
    const memories = await prisma.memory.findMany({
      where,
      include: {
        tags: {
          include: {
            tag: true
          }
        },
        patterns: {
          include: {
            pattern: true
          }
        }
      },
      orderBy: {
        [params.sortBy === 'date' ? 'originalDate' : 
         params.sortBy === 'title' ? 'title' :
         params.sortBy === 'significance' ? 'significanceScore' :
         'complexityScore']: params.sortOrder
      },
      take: params.limit,
      skip: params.offset,
    });

    // Get total count for pagination
    const total = await prisma.memory.count({ where });

    return NextResponse.json({
      memories,
      pagination: {
        total,
        limit: params.limit,
        offset: params.offset,
        hasMore: params.offset! + params.limit! < total
      }
    });
  } catch (error) {
    console.error('Error fetching memories:', error);
    return NextResponse.json(
      { error: 'Failed to fetch memories' },
      { status: 500 }
    );
  }
}

/**
 * POST /api/memories
 * Create a new memory entry
 */
export async function POST(request: NextRequest) {
  try {
    const body: CreateMemoryRequest = await request.json();

    // Validate required fields
    if (!body.title || !body.content || !body.sourceType || !body.originalDate) {
      return NextResponse.json(
        { error: 'Missing required fields: title, content, sourceType, originalDate' },
        { status: 400 }
      );
    }

    const userId = body.userId || 'default-user';

    // Create memory record
    const memory = await prisma.memory.create({
      data: {
        userId,
        title: body.title,
        content: body.content,
        sourceType: body.sourceType,
        originalDate: new Date(body.originalDate),
        analysisStatus: 'pending',
      },
    });

    // Trigger async analysis (don't wait for it)
    analyzeMemoryAsync(memory.id, memory.content, memory.title, userId).catch(error => {
      console.error(`Failed to analyze memory ${memory.id}:`, error);
    });

    return NextResponse.json({
      memory,
      message: 'Memory created successfully. Analysis in progress.'
    }, { status: 201 });
  } catch (error) {
    console.error('Error creating memory:', error);
    return NextResponse.json(
      { error: 'Failed to create memory' },
      { status: 500 }
    );
  }
}

/**
 * PUT /api/memories/:id
 * Update an existing memory
 */
export async function PUT(request: NextRequest) {
  try {
    const url = new URL(request.url);
    const id = url.pathname.split('/').pop();
    
    if (!id) {
      return NextResponse.json(
        { error: 'Memory ID is required' },
        { status: 400 }
      );
    }

    const body: UpdateMemoryRequest = await request.json();

    // Update memory
    const memory = await prisma.memory.update({
      where: { id },
      data: {
        ...(body.title && { title: body.title }),
        ...(body.content && { content: body.content }),
        ...(body.sourceType && { sourceType: body.sourceType }),
        updatedAt: new Date(),
      },
    });

    // If content changed, trigger re-analysis
    if (body.content) {
      analyzeMemoryAsync(memory.id, memory.content, memory.title, memory.userId).catch(error => {
        console.error(`Failed to re-analyze memory ${memory.id}:`, error);
      });
    }

    return NextResponse.json({
      memory,
      message: body.content ? 'Memory updated. Re-analysis in progress.' : 'Memory updated successfully.'
    });
  } catch (error) {
    console.error('Error updating memory:', error);
    return NextResponse.json(
      { error: 'Failed to update memory' },
      { status: 500 }
    );
  }
}

/**
 * DELETE /api/memories/:id
 * Delete a memory
 */
export async function DELETE(request: NextRequest) {
  try {
    const url = new URL(request.url);
    const id = url.pathname.split('/').pop();
    
    if (!id) {
      return NextResponse.json(
        { error: 'Memory ID is required' },
        { status: 400 }
      );
    }

    await prisma.memory.delete({
      where: { id },
    });

    return NextResponse.json({
      message: 'Memory deleted successfully'
    });
  } catch (error) {
    console.error('Error deleting memory:', error);
    return NextResponse.json(
      { error: 'Failed to delete memory' },
      { status: 500 }
    );
  }
}

/**
 * Async function to analyze a memory and store results
 */
async function analyzeMemoryAsync(
  memoryId: string,
  content: string,
  title: string,
  userId: string
): Promise<void> {
  try {
    // Update status to processing
    await prisma.memory.update({
      where: { id: memoryId },
      data: { analysisStatus: 'processing' }
    });

    // Get previous patterns for this user (for deduplication)
    const previousPatterns = await prisma.memoryPattern.findMany({
      where: { userId },
      select: {
        patternType: true,
        description: true,
        frequency: true,
        significance: true,
      },
    });

    // Analyze memory
    const analysisResult = await analyzer.analyzeMemory(
      content,
      title,
      previousPatterns.map(p => ({
        patternType: p.patternType as any,
        description: p.description,
        isNew: false,
        frequency: p.frequency,
        significance: p.significance,
      }))
    );

    // Update memory with analysis results
    await prisma.memory.update({
      where: { id: memoryId },
      data: {
        extractedPattern: analysisResult.extractedPattern,
        coreInsight: analysisResult.coreInsight,
        emotionalTone: analysisResult.emotionalTone,
        cognitiveType: analysisResult.cognitiveType,
        complexityScore: analysisResult.complexityScore,
        significanceScore: analysisResult.significanceScore,
        confidenceScore: analysisResult.confidenceScore,
        analysisStatus: 'completed',
      },
    });

    // Store tags
    for (const tag of analysisResult.tags) {
      // Create or get tag
      const tagRecord = await prisma.memoryTag.upsert({
        where: { name: tag.name },
        create: {
          name: tag.name,
          category: tag.category,
          usageCount: 1,
        },
        update: {
          usageCount: { increment: 1 },
        },
      });

      // Link tag to memory
      await prisma.memoryTagRelation.create({
        data: {
          memoryId,
          tagId: tagRecord.id,
          confidenceScore: tag.confidence,
          isUserCreated: false,
        },
      });
    }

    // Store or update patterns
    for (const pattern of analysisResult.relatedPatterns) {
      // Try to find existing pattern
      const existingPattern = await prisma.memoryPattern.findFirst({
        where: {
          userId,
          patternType: pattern.patternType,
          description: pattern.description,
        },
      });

      let patternRecord;
      if (existingPattern) {
        // Update existing pattern
        patternRecord = await prisma.memoryPattern.update({
          where: { id: existingPattern.id },
          data: {
            frequency: { increment: 1 },
            lastSeen: new Date(),
            significance: Math.max(existingPattern.significance, pattern.significance),
          },
        });
      } else {
        // Create new pattern
        patternRecord = await prisma.memoryPattern.create({
          data: {
            userId,
            patternType: pattern.patternType,
            title: pattern.description.substring(0, 100),
            description: pattern.description,
            frequency: 1,
            firstSeen: new Date(),
            lastSeen: new Date(),
            significance: pattern.significance,
          },
        });
      }

      // Link pattern to memory
      await prisma.memoryPatternRelation.create({
        data: {
          memoryId,
          patternId: patternRecord.id,
          relevanceScore: 1.0,
        },
      });
    }

    console.log(`Successfully analyzed memory ${memoryId}`);
  } catch (error) {
    console.error(`Error analyzing memory ${memoryId}:`, error);
    
    // Update status to failed
    await prisma.memory.update({
      where: { id: memoryId },
      data: {
        analysisStatus: 'failed',
        analysisError: error instanceof Error ? error.message : 'Unknown error',
      },
    });
  }
}
