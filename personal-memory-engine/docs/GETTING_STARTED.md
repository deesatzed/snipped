# Getting Started with Personal Memory Engine

## Quick Start Guide

This guide will help you set up and start using the Personal Memory Engine in under 10 minutes.

## Prerequisites

- Node.js 20+ installed
- PostgreSQL 12+ installed (or Docker)
- OpenAI API key with GPT-5 access
- Basic familiarity with terminal/command line

## Installation Steps

### 1. Environment Setup

```bash
# Navigate to the personal memory engine directory
cd /path/to/snipperdoodle/personal-memory-engine

# Copy environment template
cp .env.example .env

# Edit .env and add your credentials
nano .env
```

Required environment variables:
```env
DATABASE_URL="postgresql://user:password@localhost:5432/memory_engine"
OPENAI_API_KEY="sk-your-openai-key-here"
LLM_MODEL="gpt-5"
GPT5_VERBOSITY="high"
GPT5_REASONING="high"
```

### 2. Database Setup

#### Option A: Using Docker (Recommended)

```bash
# Start PostgreSQL container
docker run -d \
  --name memory-engine-db \
  -e POSTGRES_USER=memoryuser \
  -e POSTGRES_PASSWORD=memorypass \
  -e POSTGRES_DB=memory_engine \
  -p 5432:5432 \
  postgres:15

# Update your .env with:
# DATABASE_URL="postgresql://memoryuser:memorypass@localhost:5432/memory_engine"
```

#### Option B: Using Existing PostgreSQL

```bash
# Create database
createdb memory_engine

# Update DATABASE_URL in .env with your credentials
```

### 3. Initialize Database Schema

```bash
# Install dependencies (if not already done)
npm install

# Generate Prisma client
npx prisma generate --schema=./schemas/prisma-schema.prisma

# Push schema to database
npx prisma db push --schema=./schemas/prisma-schema.prisma
```

### 4. Verify Installation

```bash
# Run a quick test
node -e "
const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();
prisma.\$connect()
  .then(() => console.log('✅ Database connected!'))
  .catch(err => console.error('❌ Connection failed:', err))
  .finally(() => prisma.\$disconnect());
"
```

## Your First Memory

### Using the API

#### 1. Start the Development Server

```bash
# From the main app directory
cd ../app
npm run dev
```

The server will start at `http://localhost:3000`

#### 2. Create Your First Memory

```bash
curl -X POST http://localhost:3000/api/memories \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Morning Reflection - First Entry",
    "content": "Today I woke up feeling anxious about the upcoming presentation. This is a pattern I notice - I always get nervous before speaking in front of groups. I wonder if there is a way to manage this better.",
    "sourceType": "journal",
    "originalDate": "2025-10-18T08:00:00Z"
  }'
```

Expected response:
```json
{
  "memory": {
    "id": "clx123abc...",
    "title": "Morning Reflection - First Entry",
    "analysisStatus": "pending",
    ...
  },
  "message": "Memory created successfully. Analysis in progress."
}
```

#### 3. Check Analysis Status

```bash
# Wait 10-15 seconds for AI analysis to complete
curl http://localhost:3000/api/memories?limit=1
```

You should see:
- `analysisStatus: "completed"`
- `coreInsight`: AI-extracted insight
- `emotionalTone`: Detected emotion
- `tags`: Auto-generated tags
- `patterns`: Identified patterns

### Using the UI (Coming Soon)

Navigate to `http://localhost:3000/memories` to use the visual interface.

## Understanding the Output

### Memory Analysis Result

```json
{
  "id": "clx123abc",
  "title": "Morning Reflection - First Entry",
  "content": "Today I woke up feeling anxious...",
  
  // AI Analysis Results
  "coreInsight": "Recurring anxiety before public speaking presentations",
  "extractedPattern": "Pre-presentation anxiety pattern",
  "emotionalTone": "anxiety",
  "cognitiveType": "self-awareness",
  "complexityScore": 0.65,
  "significanceScore": 0.75,
  "confidenceScore": 0.9,
  
  // Relationships
  "tags": [
    { "name": "anxiety", "category": "emotional" },
    { "name": "work-related", "category": "contextual" },
    { "name": "self-awareness", "category": "cognitive" }
  ],
  
  "patterns": [
    {
      "description": "Pre-presentation anxiety pattern",
      "frequency": 1,
      "significance": 0.75
    }
  ]
}
```

### What Each Field Means

- **coreInsight**: The universal pattern extracted from your specific situation
- **emotionalTone**: Primary emotion detected (anxiety, joy, frustration, etc.)
- **complexityScore**: How sophisticated your thinking is (0-1)
- **significanceScore**: How important this entry is (0-1)
- **tags**: Multi-dimensional categorization
- **patterns**: Recurring themes identified

## Common Use Cases

### 1. Daily Journaling

```bash
# Morning reflection
curl -X POST http://localhost:3000/api/memories \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Morning Pages - Oct 18",
    "content": "Your journal entry here...",
    "sourceType": "journal",
    "originalDate": "2025-10-18T07:00:00Z"
  }'
```

### 2. Meeting Notes

```bash
curl -X POST http://localhost:3000/api/memories \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Team Standup - Product Discussion",
    "content": "Key decisions and insights from meeting...",
    "sourceType": "meeting-notes",
    "originalDate": "2025-10-18T10:00:00Z"
  }'
```

### 3. Quick Thoughts

```bash
curl -X POST http://localhost:3000/api/memories \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Idea: New Feature Concept",
    "content": "What if we could...",
    "sourceType": "note",
    "originalDate": "2025-10-18T14:30:00Z"
  }'
```

## Searching Your Memories

### Search by Date Range

```bash
curl "http://localhost:3000/api/memories?startDate=2025-10-01&endDate=2025-10-31"
```

### Search by Emotional Tone

```bash
curl "http://localhost:3000/api/memories?emotionalTone=anxiety"
```

### Search by Tags

```bash
curl "http://localhost:3000/api/memories?tags=work-related,anxiety"
```

### Search by Source Type

```bash
curl "http://localhost:3000/api/memories?sourceType=journal"
```

## Viewing Patterns

### Get All Patterns

```bash
curl http://localhost:3000/api/memories/patterns
```

### Get Pattern Timeline

```bash
curl http://localhost:3000/api/memories/patterns/timeline
```

## Generating Insights

### Get Insights for Last Month

```bash
curl "http://localhost:3000/api/memories/insights?timeframe=last-month"
```

Expected output:
```json
{
  "insights": [
    {
      "title": "Anxiety Pattern Increasing",
      "description": "Mentions of anxiety increased 40% this month...",
      "insightType": "warning",
      "priority": "high",
      "recommendations": [
        {
          "action": "Consider scheduling stress management activities",
          "difficulty": "easy",
          "expectedImpact": "high"
        }
      ]
    }
  ]
}
```

## Best Practices

### 1. Write Naturally
- Don't worry about structure or formatting
- Write as if you're talking to yourself
- Include specific details and emotions

### 2. Be Consistent
- Try to write daily or at regular intervals
- Use consistent source types
- Date entries accurately

### 3. Review Patterns
- Check your patterns weekly
- Look for trends in your insights
- Act on recommendations

### 4. Privacy First
- Your data stays in your database
- AI analysis is private (OpenAI doesn't train on your data)
- You can export or delete everything

## Troubleshooting

### Database Connection Failed

```bash
# Check if PostgreSQL is running
docker ps | grep memory-engine-db

# Or for local PostgreSQL
pg_isready

# Test connection
psql $DATABASE_URL -c "SELECT 1"
```

### AI Analysis Stuck on "Pending"

```bash
# Check for errors in the logs
# Look for API key issues or rate limits

# Manually trigger re-analysis
curl -X POST http://localhost:3000/api/memories/analyze
```

### OpenAI API Errors

Common issues:
- **Invalid API key**: Check your `.env` file
- **Rate limit**: Wait a few seconds and retry
- **Model not available**: Ensure you have GPT-5 access

### Schema Mismatch

```bash
# Reset database (WARNING: deletes all data)
npx prisma db push --schema=./schemas/prisma-schema.prisma --force-reset

# Or migrate properly
npx prisma migrate dev --schema=./schemas/prisma-schema.prisma
```

## Next Steps

1. **Add More Memories**: Build up your memory library (aim for 10-20 entries)
2. **Explore Patterns**: See what recurring themes emerge
3. **Generate Insights**: Run your first insight analysis
4. **Customize Tags**: Add your own custom tags
5. **Set Up Automation**: Schedule regular insight generation

## Advanced Usage

### Batch Import

```bash
# Import multiple memories from a file
node scripts/import-memories.js --file=my-journal.json
```

### Export Data

```bash
# Export all your memories
curl http://localhost:3000/api/memories/export > my-memories.json
```

### Custom Analysis

```bash
# Trigger custom analysis with specific parameters
curl -X POST http://localhost:3000/api/memories/analyze \
  -H "Content-Type: application/json" \
  -d '{
    "memoryIds": ["id1", "id2"],
    "analysisType": "deep",
    "focusAreas": ["emotional-patterns", "decision-making"]
  }'
```

## Getting Help

- **Documentation**: See `/docs` folder for detailed guides
- **API Reference**: See `docs/API_REFERENCE.md`
- **Examples**: See `examples/` folder
- **Issues**: Check existing issues or create a new one

## What's Next?

Now that you have the basics working:

1. **Build Your Library**: Add 20-30 memories to see patterns emerge
2. **Explore Insights**: Generate your first insights after a week
3. **Customize**: Adjust AI prompts for your needs
4. **Integrate**: Connect with other tools (calendar, tasks, etc.)

Happy memory tracking! 🧠✨
