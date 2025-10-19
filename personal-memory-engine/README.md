# 🧠 Personal Memory Compression Engine

**Transform thousands of personal notes into searchable life patterns**

---

## 🎉 NEW: ClipMind - Intelligent Clipboard Manager

**We've built ClipMind** - an AI-powered clipboard manager on this platform!

- 📋 **Unlimited clipboard history** with instant search
- 🤖 **AI pattern detection** - learns what you copy repeatedly
- ✨ **Auto-generates snippets** from your patterns
- 🔒 **Security scanning** - detects API keys, passwords
- 🔐 **100% private** - all AI runs locally (Ollama)

### Quick Start ClipMind

```bash
cd personal-memory-engine
./start-clipmind.sh
# Press Cmd+Shift+V to use!
```

📖 **Full ClipMind documentation**: See [README_CLIPMIND.md](./README_CLIPMIND.md) | [GETTING_STARTED.md](./GETTING_STARTED.md) | [BLOG_ANNOUNCEMENT.md](./BLOG_ANNOUNCEMENT.md)

---

## 🚀 Quick Start with Docker (Memory Engine)

The fastest way to get started:

```bash
cd personal-memory-engine
./docker-start.sh
```

Or using Make:

```bash
make setup  # Initial setup
make up     # Start services
```

**Access**: 
- UI: http://localhost:8080
- API: http://localhost:3000/api

📖 **Full Docker guide**: See [DOCKER_SETUP.md](./DOCKER_SETUP.md)

---

## Overview

The Personal Memory Engine extends Snipperdoodle's core pattern recognition technology to analyze personal content (journals, notes, meeting transcripts, voice memos) and extract recurring themes, decision patterns, and insights.

### Novel Value Proposition

- **98% Compression**: 1 year of daily journals → 20-50 key life patterns
- **Pattern Recognition**: Identifies recurring themes across thousands of entries
- **Longitudinal Analysis**: Track how your thinking evolves over time
- **Searchable Insights**: "Show me all times I solved a problem like this"
- **Privacy-First**: On-device processing or encrypted cloud storage

## Key Features

### 🎯 Core Capabilities

1. **Memory Pattern Extraction**
   - Identifies recurring themes in personal notes
   - Distinguishes core insights from situational details
   - Generalizes patterns across different contexts

2. **Multi-Dimensional Tagging**
   - **Emotional**: `anxiety`, `joy`, `frustration`, `clarity`
   - **Cognitive**: `decision-making`, `problem-solving`, `creative-insight`
   - **Behavioral**: `procrastination-pattern`, `productivity-trigger`, `relationship-dynamic`
   - **Temporal**: `morning-thoughts`, `late-night-reflection`, `quarterly-review`

3. **Intelligent Deduplication**
   - "You've written about this fear 23 times in different ways"
   - Consolidates repetitive thoughts into core patterns

4. **Complexity Scoring**
   - Track cognitive sophistication over time
   - Identify periods of deep vs shallow thinking
   - Mental health indicators

5. **Contextual Search**
   - Semantic search across all memories
   - Find patterns, not just keywords
   - Time-based filtering and trend analysis

## Architecture

### Data Flow

```
Personal Content Input
    ↓
Content Validation & Preprocessing
    ↓
AI Pattern Extraction (GPT-5)
    ↓
Memory Pattern Database
    ↓
Multi-Dimensional Tagging
    ↓
Searchable Memory Library
```

### Tech Stack

- **Backend**: Node.js + TypeScript (reuses Snipperdoodle infrastructure)
- **Database**: PostgreSQL with Prisma ORM
- **AI**: GPT-5 for pattern extraction and analysis
- **Privacy**: Optional on-device processing, E2E encryption
- **Frontend**: Next.js 15 + React 19

## Database Schema

### Core Tables

```prisma
model Memory {
  id              String   @id @default(cuid())
  userId          String
  title           String
  content         Text
  sourceType      String   // journal, note, transcript, voice-memo
  originalDate    DateTime
  createdAt       DateTime @default(now())
  
  // AI Analysis Results
  extractedPattern Text?
  coreInsight      Text?
  emotionalTone    String?
  complexityScore  Float?
  confidenceScore  Float?
  
  // Relationships
  patterns        MemoryPattern[]
  tags            MemoryTag[]
}

model MemoryPattern {
  id              String   @id @default(cuid())
  patternType     String   // recurring-theme, decision-pattern, emotional-pattern
  description     Text
  frequency       Int      // how many memories share this pattern
  firstSeen       DateTime
  lastSeen        DateTime
  
  // Pattern metadata
  significance    Float    // 0-1 score
  evolution       Json?    // how pattern changed over time
  
  memories        Memory[]
  tags            MemoryTag[]
}

model MemoryTag {
  id              String   @id @default(cuid())
  name            String   @unique
  category        String   // emotional, cognitive, behavioral, temporal
  color           String?
  
  memories        Memory[]
  patterns        MemoryPattern[]
}
```

## API Endpoints

### Memory Management
- `POST /api/memories` - Add new memory entry
- `GET /api/memories` - Retrieve memories with filtering
- `GET /api/memories/:id` - Get specific memory
- `PUT /api/memories/:id` - Update memory
- `DELETE /api/memories/:id` - Delete memory

### Pattern Analysis
- `POST /api/memories/analyze` - Trigger AI pattern extraction
- `GET /api/memories/patterns` - Get all extracted patterns
- `GET /api/memories/patterns/:id` - Get specific pattern with related memories
- `GET /api/memories/patterns/timeline` - Pattern evolution over time

### Search & Discovery
- `GET /api/memories/search?q=<query>` - Semantic search
- `GET /api/memories/tags` - Get all tags with statistics
- `GET /api/memories/insights` - Get AI-generated insights
- `GET /api/memories/timeline` - Chronological view with patterns

### Analytics
- `GET /api/memories/stats` - Usage statistics
- `GET /api/memories/complexity-trend` - Cognitive complexity over time
- `GET /api/memories/emotional-analysis` - Emotional pattern analysis

## AI Prompts

### Pattern Extraction Prompt

See `prompts/extract_memory_patterns.txt` for the specialized GPT-5 prompt that:
- Identifies recurring themes across entries
- Distinguishes core insights from situational details
- Extracts emotional and cognitive patterns
- Generates multi-dimensional tags
- Scores pattern significance and complexity

### Insight Generation Prompt

See `prompts/generate_insights.txt` for longitudinal analysis that:
- Tracks pattern evolution over time
- Identifies behavioral changes
- Suggests connections between patterns
- Generates actionable insights

## Privacy & Security

### Privacy-First Design

1. **Data Ownership**: Users own all their memory data
2. **Encryption**: E2E encryption for cloud storage
3. **Local Processing**: Optional on-device AI processing
4. **Export**: Full data export in standard formats (JSON, Markdown)
5. **Deletion**: Complete data deletion on request

### Security Measures

- User authentication via NextAuth.js
- API rate limiting
- Input validation and sanitization
- Secure file handling
- GDPR/CCPA compliance

## Usage Examples

### Adding a Journal Entry

```typescript
const memory = await fetch('/api/memories', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    title: 'Morning Reflection - Oct 18, 2025',
    content: 'Woke up feeling anxious about the presentation...',
    sourceType: 'journal',
    originalDate: '2025-10-18T08:00:00Z'
  })
});
```

### Searching for Patterns

```typescript
const patterns = await fetch('/api/memories/search?q=anxiety+presentations');
// Returns: All memories and patterns related to presentation anxiety
```

### Getting Insights

```typescript
const insights = await fetch('/api/memories/insights?timeframe=last-year');
// Returns: AI-generated insights about your patterns over the past year
```

## Roadmap

### Phase 1: MVP (Current)
- [x] Core architecture design
- [ ] Database schema implementation
- [ ] Basic API endpoints
- [ ] AI prompt engineering
- [ ] Simple UI for memory input

### Phase 2: Pattern Analysis
- [ ] Advanced pattern extraction
- [ ] Multi-dimensional tagging
- [ ] Pattern evolution tracking
- [ ] Insight generation

### Phase 3: Advanced Features
- [ ] Voice memo transcription
- [ ] Meeting transcript integration
- [ ] Mobile app
- [ ] Collaborative patterns (opt-in, anonymized)

### Phase 4: Intelligence Layer
- [ ] Predictive insights
- [ ] Behavioral recommendations
- [ ] Integration with calendar/tasks
- [ ] Personal AI assistant

## Comparison to Existing Tools

| Feature | Memory Engine | Notion | Day One | Evernote |
|---------|--------------|--------|---------|----------|
| Pattern Extraction | ✅ AI-powered | ❌ Manual | ❌ Manual | ❌ Manual |
| Deduplication | ✅ 98% compression | ❌ None | ❌ None | ❌ None |
| Longitudinal Analysis | ✅ Automated | ❌ Manual | ⚠️ Basic | ❌ None |
| Semantic Search | ✅ Pattern-based | ⚠️ Keyword | ⚠️ Keyword | ⚠️ Keyword |
| Insight Generation | ✅ AI-generated | ❌ None | ❌ None | ❌ None |
| Privacy-First | ✅ E2E encryption | ⚠️ Cloud-only | ⚠️ Cloud-only | ⚠️ Cloud-only |

## Getting Started

### Prerequisites
- Node.js 20+
- PostgreSQL 12+
- OpenAI API key (GPT-5 access)

### Installation

```bash
cd personal-memory-engine

# Install dependencies
npm install

# Setup environment
cp .env.example .env
# Add your OPENAI_API_KEY and DATABASE_URL

# Initialize database
npx prisma generate
npx prisma db push

# Start development server
npm run dev
```

### Quick Test

```bash
# Add a test memory
curl -X POST http://localhost:3000/api/memories \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Test Memory",
    "content": "This is a test of the memory engine",
    "sourceType": "note",
    "originalDate": "2025-10-18T10:00:00Z"
  }'

# Trigger pattern analysis
curl -X POST http://localhost:3000/api/memories/analyze
```

## Contributing

This is an experimental extension of Snipperdoodle. Contributions welcome!

### Development Guidelines
- Follow TypeScript strict mode
- Write tests for new features
- Document AI prompts thoroughly
- Respect privacy-first principles

## License

Same as parent Snipperdoodle project - designed for personal/internal use.

---

**Built with ❤️ for people who want to understand their own thinking patterns**
