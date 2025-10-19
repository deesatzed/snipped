# Personal Memory Engine - Architecture

## System Overview

The Personal Memory Engine extends Snipperdoodle's core pattern recognition technology to analyze personal content and extract meaningful life patterns. It transforms thousands of unstructured personal notes into a searchable, insightful knowledge base.

## Core Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     User Interface Layer                     │
│  (Next.js 15 + React 19 - Memory Input, Search, Insights)   │
└────────────────────────┬────────────────────────────────────┘
                         │
┌────────────────────────┴────────────────────────────────────┐
│                      API Layer (REST)                        │
│  /api/memories  /api/patterns  /api/insights  /api/search   │
└────────────────────────┬────────────────────────────────────┘
                         │
┌────────────────────────┴────────────────────────────────────┐
│                   Business Logic Layer                       │
│  MemoryAnalyzer  PatternExtractor  InsightGenerator         │
└─────────┬──────────────────────────────────────────┬────────┘
          │                                           │
┌─────────┴─────────┐                    ┌───────────┴────────┐
│   AI Engine       │                    │  Data Layer        │
│   (GPT-5 API)     │                    │  (PostgreSQL +     │
│   Pattern         │                    │   Prisma ORM)      │
│   Extraction      │                    │                    │
└───────────────────┘                    └────────────────────┘
```

## Component Breakdown

### 1. Data Layer

**Technology**: PostgreSQL + Prisma ORM

**Core Tables**:
- `memories`: Individual memory entries with content and metadata
- `memory_patterns`: Extracted recurring patterns
- `memory_tags`: Multi-dimensional categorization tags
- `memory_insights`: AI-generated longitudinal insights
- Junction tables for many-to-many relationships

**Key Features**:
- ACID compliance for data integrity
- Efficient indexing for fast queries
- JSONB fields for flexible metadata storage
- Cascade deletes for referential integrity

### 2. Business Logic Layer

**MemoryAnalyzer** (`lib/memory-analyzer.ts`)
- Orchestrates AI analysis workflow
- Manages OpenAI API interactions
- Handles batch processing
- Consolidates patterns across memories

**Key Methods**:
```typescript
analyzeMemory(content, title, previousPatterns) → MemoryAnalysisResult
generateInsights(memories, patterns, timeframe) → InsightGenerationResult
batchAnalyzeMemories(memories) → Map<id, AnalysisResult>
```

### 3. AI Engine

**Technology**: OpenAI GPT-5 API

**Two Core Prompts**:

1. **Pattern Extraction** (`prompts/extract_memory_patterns.txt`)
   - Analyzes individual memory entries
   - Extracts core insights and patterns
   - Generates multi-dimensional tags
   - Identifies emotional and cognitive patterns
   - Scores complexity and significance

2. **Insight Generation** (`prompts/generate_insights.txt`)
   - Analyzes collections of memories over time
   - Identifies trends and connections
   - Generates actionable recommendations
   - Celebrates progress and warns of issues

**AI Configuration**:
- Model: GPT-5 (configurable via env)
- Response format: JSON (structured output)
- Temperature: 0.3 for analysis, 0.4 for insights
- Rate limiting: 5 concurrent requests max

### 4. API Layer

**REST Endpoints**:

**Memory Management**:
- `POST /api/memories` - Create new memory
- `GET /api/memories` - List/filter memories
- `GET /api/memories/:id` - Get specific memory
- `PUT /api/memories/:id` - Update memory
- `DELETE /api/memories/:id` - Delete memory

**Pattern Analysis**:
- `POST /api/memories/analyze` - Trigger batch analysis
- `GET /api/memories/patterns` - List all patterns
- `GET /api/memories/patterns/:id` - Get pattern details
- `GET /api/memories/patterns/timeline` - Pattern evolution

**Search & Discovery**:
- `GET /api/memories/search?q=<query>` - Semantic search
- `GET /api/memories/tags` - Tag statistics
- `GET /api/memories/insights` - Generated insights

**Analytics**:
- `GET /api/memories/stats` - Usage statistics
- `GET /api/memories/complexity-trend` - Cognitive trends
- `GET /api/memories/emotional-analysis` - Emotional patterns

### 5. User Interface Layer

**Technology**: Next.js 15 + React 19 + TailwindCSS

**Key Views**:
- Memory Input (journal entry, note capture)
- Timeline View (chronological memory browser)
- Pattern Explorer (visual pattern network)
- Insight Dashboard (AI-generated insights)
- Search Interface (semantic search)

## Data Flow

### Memory Creation Flow

```
1. User Input
   ↓
2. API: POST /api/memories
   ↓
3. Database: Create memory record (status: pending)
   ↓
4. Return memory ID to user (immediate response)
   ↓
5. Async: Trigger AI analysis
   ↓
6. AI: Extract patterns, tags, insights
   ↓
7. Database: Update memory with analysis results
   ↓
8. Database: Create/update pattern records
   ↓
9. Database: Link tags to memory
   ↓
10. Status: completed (or failed with error)
```

### Insight Generation Flow

```
1. User Request (or scheduled job)
   ↓
2. API: GET /api/memories/insights?timeframe=last-month
   ↓
3. Database: Fetch memories + patterns for timeframe
   ↓
4. Business Logic: Aggregate data
   ↓
5. AI: Generate insights from patterns
   ↓
6. Database: Store insights
   ↓
7. Return insights to user
```

## Pattern Recognition Algorithm

### Phase 1: Individual Analysis
1. Parse memory content
2. Extract core insight (generalize from specific)
3. Identify emotional tone and intensity
4. Classify cognitive type
5. Generate multi-dimensional tags
6. Score complexity and significance

### Phase 2: Pattern Matching
1. Compare to existing patterns (deduplication)
2. If match found: increment frequency, update last seen
3. If new: create pattern record
4. Link memory to pattern(s)

### Phase 3: Pattern Evolution
1. Track pattern frequency over time
2. Identify trends (increasing, decreasing, stable)
3. Detect pattern transformations
4. Note pattern resolutions

### Phase 4: Insight Generation
1. Analyze pattern collections
2. Identify correlations and connections
3. Generate trend insights
4. Create recommendations
5. Celebrate progress

## Scoring Systems

### Complexity Score (0-1)
- **0.0-0.3**: Simple, surface-level thoughts
- **0.4-0.6**: Moderate depth, some reflection
- **0.7-0.9**: Deep analysis, multiple perspectives
- **0.9-1.0**: Highly sophisticated, meta-cognitive

**Factors**:
- Depth of self-reflection
- Multiple perspectives considered
- Connections between ideas
- Meta-cognitive awareness

### Significance Score (0-1)
- **0.0-0.3**: Routine/mundane
- **0.4-0.6**: Moderately significant
- **0.7-1.0**: Highly significant, breakthrough

**Factors**:
- Emotional intensity
- Insight depth
- Potential behavioral impact
- Novelty of realization

### Confidence Score (0-1)
- AI's confidence in analysis accuracy
- Based on content clarity and pattern strength
- Lower confidence = more ambiguous content

## Privacy & Security Architecture

### Data Protection
1. **User Isolation**: All queries filtered by userId
2. **Encryption**: E2E encryption for sensitive content (optional)
3. **Access Control**: API authentication via NextAuth.js
4. **Data Ownership**: Users can export/delete all data

### Privacy Features
- **Local Processing**: Optional on-device AI (future)
- **Anonymization**: Insights can be anonymized for research
- **Opt-out**: Users control AI analysis on/off
- **Retention**: Configurable data retention policies

## Scalability Considerations

### Current Design (Single User / Small Team)
- PostgreSQL on single instance
- Synchronous API responses
- In-memory caching minimal

### Future Scaling (Multi-User SaaS)
- **Database**: Read replicas, connection pooling
- **API**: Rate limiting per user, request queuing
- **AI**: Batch processing, result caching
- **Storage**: CDN for static assets, S3 for files
- **Search**: Elasticsearch for semantic search

## Performance Optimization

### Database Optimization
- Indexes on: userId, originalDate, analysisStatus, tags
- Partial indexes for common queries
- JSONB indexes for metadata queries

### API Optimization
- Pagination (limit/offset)
- Selective field loading (Prisma select)
- Response caching (Redis future)
- Async processing for AI analysis

### AI Optimization
- Batch processing (5 concurrent max)
- Result caching for identical content
- Prompt optimization for token efficiency
- Rate limit handling with exponential backoff

## Error Handling

### API Errors
- 400: Bad request (validation errors)
- 401: Unauthorized (auth required)
- 404: Not found
- 429: Rate limit exceeded
- 500: Internal server error

### AI Errors
- Retry logic (3 attempts with backoff)
- Fallback to partial analysis
- Error logging to database
- User notification of failures

### Database Errors
- Transaction rollback on failure
- Referential integrity enforcement
- Cascade delete protection
- Backup and recovery procedures

## Monitoring & Observability

### Metrics to Track
- Memory creation rate
- Analysis completion time
- AI API latency and errors
- Pattern extraction accuracy
- User engagement (views, searches)

### Logging
- API request/response logs
- AI analysis logs (prompts, results)
- Error logs with stack traces
- Performance metrics

## Testing Strategy

### Unit Tests
- MemoryAnalyzer methods
- Pattern consolidation logic
- Tag extraction
- Scoring algorithms

### Integration Tests
- API endpoint functionality
- Database operations
- AI integration (mocked)

### E2E Tests
- Full memory creation flow
- Pattern extraction workflow
- Insight generation
- Search functionality

## Deployment Architecture

### Development
- Local PostgreSQL (Docker)
- Local Next.js dev server
- OpenAI API (dev key)

### Production
- Managed PostgreSQL (AWS RDS / Supabase)
- Next.js on Vercel / self-hosted
- OpenAI API (production key)
- CDN for static assets

## Future Enhancements

### Phase 2 Features
- Voice memo transcription (Whisper API)
- Meeting transcript integration
- Mobile app (React Native)
- Collaborative patterns (opt-in)

### Phase 3 Features
- Predictive insights (ML models)
- Behavioral recommendations
- Calendar/task integration
- Personal AI assistant

### Phase 4 Features
- Multi-modal analysis (images, audio)
- Real-time pattern detection
- Social features (anonymous sharing)
- Research partnerships (aggregated data)

## Technology Stack Summary

| Layer | Technology | Purpose |
|-------|-----------|---------|
| Frontend | Next.js 15 + React 19 | UI framework |
| Styling | TailwindCSS + Radix UI | Design system |
| Backend | Node.js + TypeScript | API server |
| Database | PostgreSQL + Prisma | Data persistence |
| AI | OpenAI GPT-5 | Pattern extraction |
| Auth | NextAuth.js | User authentication |
| Deployment | Vercel / Docker | Hosting |

## Configuration

### Environment Variables
```bash
DATABASE_URL="postgresql://user:pass@host:port/db"
OPENAI_API_KEY="sk-..."
LLM_MODEL="gpt-5"
GPT5_VERBOSITY="high"
GPT5_REASONING="high"
NEXTAUTH_SECRET="..."
NEXTAUTH_URL="http://localhost:3000"
```

### Prisma Configuration
```prisma
datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")
}

generator client {
  provider = "prisma-client-js"
}
```

## Conclusion

The Personal Memory Engine architecture is designed to be:
- **Scalable**: From single user to multi-tenant SaaS
- **Extensible**: Easy to add new analysis types
- **Privacy-First**: User data ownership and control
- **Performant**: Optimized for fast queries and analysis
- **Maintainable**: Clean separation of concerns

This architecture leverages Snipperdoodle's proven pattern recognition technology while adapting it for the unique challenges of personal memory analysis.
