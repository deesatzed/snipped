# AI Retrieval & Query Construction Enhancement Plan

**Date**: 2025-10-18  
**Current Status**: Basic keyword search only  
**Opportunity**: Significant improvements possible

---

## 🎯 Current State Analysis

### What We Have Now ✅
1. **180 SQL snippets** with metadata
2. **Basic keyword search** (case-insensitive substring match)
3. **Metadata available**:
   - Title/explanation
   - Category (reporting, data-staging, general)
   - Tags (mostly empty)
   - Complexity (low, medium)
   - Confidence scores
   - Repair history
   - Validity status

### Current Limitations ❌
1. **No semantic search** - Can't find "patient data" when searching "medical records"
2. **No context understanding** - Doesn't understand query intent
3. **No AI-powered suggestions** - Can't recommend related snippets
4. **No query construction** - Can't build queries from natural language
5. **No pattern recognition** - Doesn't learn from usage patterns
6. **Limited metadata** - Tags are mostly empty
7. **No embeddings** - Can't do similarity search

---

## 🚀 Enhancement Opportunities

### Phase 1: Semantic Search (High Impact, 2-3 days)

#### 1.1 Vector Embeddings
**Goal**: Enable semantic similarity search

**Implementation**:
```typescript
// Add to snippet schema
model snippets {
  // ... existing fields
  embedding Vector(1536)  // OpenAI ada-002 embeddings
  embeddingModel String @default("text-embedding-ada-002")
  embeddingUpdatedAt DateTime?
}
```

**Benefits**:
- Find similar snippets by meaning, not just keywords
- "Show me queries that calculate patient wait times" → finds ROW_NUMBER() OVER patterns
- Cross-reference related patterns

**Tools Needed**:
- OpenAI Embeddings API
- pgvector extension for PostgreSQL
- Batch embedding generation script

**Estimated ROI**: 10x better retrieval accuracy

---

#### 1.2 Enhanced Metadata Extraction
**Goal**: Automatically extract rich metadata from SQL

**Extract**:
```json
{
  "tables_referenced": ["pat_enc", "order_med", "clarity_dep"],
  "columns_used": ["PAT_ENC_CSN_ID", "DISPLAY_NAME", "order_status_c"],
  "operations": ["JOIN", "GROUP BY", "WINDOW FUNCTION"],
  "functions": ["COALESCE", "ROW_NUMBER", "DATEDIFF"],
  "patterns": ["CTE", "subquery", "FOR XML PATH"],
  "business_domain": ["emergency_department", "medication_orders"],
  "data_sources": ["Clarity", "Epic"],
  "output_type": ["aggregation", "patient_list", "metrics"]
}
```

**Implementation**:
```python
# Add to snippet_agents.py
class MetadataExtractor:
    def extract_advanced_metadata(self, sql: str) -> dict:
        return {
            "tables": self._extract_tables(sql),
            "joins": self._extract_joins(sql),
            "aggregations": self._extract_aggregations(sql),
            "window_functions": self._extract_window_functions(sql),
            "business_entities": self._extract_business_entities(sql),
            "complexity_metrics": self._calculate_complexity(sql)
        }
```

**Benefits**:
- Better categorization
- More accurate search
- Pattern-based recommendations

---

### Phase 2: AI-Powered Query Construction (High Impact, 3-4 days)

#### 2.1 Natural Language to SQL
**Goal**: Convert user questions to SQL queries

**Example Flow**:
```
User: "Show me all patients who received opioids in the ED"

AI Analysis:
1. Identify entities: patients, medications (opioids), location (ED)
2. Find relevant snippets with similar patterns
3. Extract common patterns:
   - Medication queries use order_med table
   - Opioid searches use LIKE '%oxycodone%' OR '%hydromorphone%'
   - ED filtering uses FIRST_EMERGENCY_DEPARTMENT_ID
4. Construct query using best matching snippets
5. Return query + source snippets for verification
```

**Implementation**:
```typescript
// New API endpoint
POST /api/ai/construct-query
{
  "question": "Show me all patients who received opioids in the ED",
  "context": {
    "database": "Epic Clarity",
    "user_role": "clinical_analyst"
  }
}

Response:
{
  "query": "SELECT DISTINCT p.PAT_ID, p.PAT_NAME, om.DISPLAY_NAME...",
  "confidence": 0.85,
  "source_snippets": ["id1", "id2", "id3"],
  "explanation": "Combined patterns from 3 similar queries",
  "warnings": ["Verify opioid medication list is complete"]
}
```

**AI Components**:
1. **Intent Classifier**: Understand what user wants
2. **Entity Extractor**: Identify tables, columns, filters
3. **Pattern Matcher**: Find similar snippets
4. **Query Composer**: Combine patterns intelligently
5. **Validator**: Check syntax and logic

**Benefits**:
- Non-SQL users can query data
- Faster query development
- Learn from existing patterns
- Reduce errors

---

#### 2.2 Snippet Recommendation Engine
**Goal**: Suggest relevant snippets based on context

**Recommendation Types**:
```typescript
interface Recommendation {
  type: 'similar' | 'complementary' | 'next_step' | 'alternative';
  snippet_id: string;
  reason: string;
  confidence: number;
}

// Example
{
  type: 'complementary',
  snippet_id: 'abc123',
  reason: 'This snippet shows how to join patient demographics to your medication query',
  confidence: 0.92
}
```

**Recommendation Strategies**:
1. **Similar Patterns**: Same tables/operations
2. **Complementary**: Adds missing functionality
3. **Next Steps**: Common follow-up queries
4. **Alternatives**: Different approaches to same goal
5. **Error Fixes**: Solutions to common issues

**Implementation**:
```python
class RecommendationEngine:
    def recommend(self, current_snippet_id: str, context: dict) -> List[Recommendation]:
        # Get current snippet
        snippet = self.get_snippet(current_snippet_id)
        
        # Find similar by embeddings
        similar = self.find_similar_by_embedding(snippet.embedding, top_k=10)
        
        # Find complementary by metadata
        complementary = self.find_complementary(snippet.metadata)
        
        # Find by usage patterns
        next_steps = self.find_by_usage_pattern(current_snippet_id)
        
        # Rank and return
        return self.rank_recommendations([similar, complementary, next_steps])
```

---

### Phase 3: Advanced AI Features (Medium Impact, 2-3 days)

#### 3.1 Query Optimization Suggestions
**Goal**: AI suggests improvements to queries

**Features**:
```typescript
interface OptimizationSuggestion {
  type: 'performance' | 'readability' | 'best_practice';
  current: string;
  suggested: string;
  reason: string;
  impact: 'high' | 'medium' | 'low';
}

// Example
{
  type: 'performance',
  current: 'SELECT * FROM large_table WHERE...',
  suggested: 'SELECT col1, col2, col3 FROM large_table WHERE...',
  reason: 'Selecting specific columns reduces data transfer by 80%',
  impact: 'high'
}
```

**AI Analysis**:
- Detect missing indexes
- Identify N+1 query patterns
- Suggest query rewrites
- Flag potential performance issues
- Recommend best practices

---

#### 3.2 Automatic Tagging & Categorization
**Goal**: AI automatically tags and categorizes snippets

**Current Issue**: Most tags are empty

**AI Solution**:
```python
class AutoTagger:
    def tag_snippet(self, snippet: Snippet) -> List[str]:
        tags = []
        
        # Pattern-based tags
        if 'ROW_NUMBER()' in snippet.content:
            tags.append('window-function')
        if 'FOR XML PATH' in snippet.content:
            tags.append('string-concatenation')
        
        # AI-based tags (using GPT-4)
        ai_tags = self.gpt4_extract_tags(snippet.content)
        tags.extend(ai_tags)
        
        # Business domain tags
        domain_tags = self.extract_business_domain(snippet.content)
        tags.extend(domain_tags)
        
        return list(set(tags))
```

**Tag Categories**:
- **Technical**: window-function, CTE, subquery, join
- **Business**: patient-data, medication-orders, billing
- **Complexity**: simple, intermediate, advanced
- **Data Source**: epic, clarity, custom
- **Output**: report, metric, list, dashboard

---

#### 3.3 Snippet Explanation Generator
**Goal**: AI generates human-readable explanations

**Current**: "Data retrieval query" (too generic)

**Enhanced**:
```typescript
interface SnippetExplanation {
  summary: string;
  purpose: string;
  key_operations: string[];
  business_value: string;
  prerequisites: string[];
  output_description: string;
}

// Example
{
  summary: "Calculates patient room time metrics for ED visits",
  purpose: "Track emergency department throughput and identify bottlenecks",
  key_operations: [
    "Uses ROW_NUMBER() to rank room assignments",
    "Calculates time differences across date boundaries",
    "Handles null values with COALESCE"
  ],
  business_value: "Helps identify delays in patient flow and optimize staffing",
  prerequisites: ["Access to pat_enc table", "ED department IDs"],
  output_description: "One row per patient visit with room time metrics"
}
```

---

### Phase 4: Learning & Adaptation (High Impact, 3-5 days)

#### 4.1 Usage Pattern Learning
**Goal**: Learn from how users interact with snippets

**Track**:
```typescript
interface UsageEvent {
  user_id: string;
  snippet_id: string;
  action: 'view' | 'copy' | 'modify' | 'combine';
  context: {
    search_query?: string;
    previous_snippet?: string;
    session_goal?: string;
  };
  timestamp: Date;
}
```

**Learn**:
- Which snippets are used together
- Common modification patterns
- Successful search queries
- User preferences by role

**Apply**:
- Improve search ranking
- Better recommendations
- Personalized results
- Trend detection

---

#### 4.2 Query Template Generation
**Goal**: Create reusable templates from patterns

**Example**:
```sql
-- Template detected from 15 similar snippets
SELECT 
  {{patient_identifier}},
  {{medication_fields}},
  {{time_filters}}
FROM order_med om
WHERE om.order_status_c IN ({{active_statuses}})
  AND om.DISPLAY_NAME LIKE {{medication_pattern}}
  {{optional_ed_filter}}
```

**Benefits**:
- Faster query creation
- Consistent patterns
- Reduced errors
- Knowledge capture

---

## 📊 Implementation Roadmap

### Quick Wins (1 week)
1. **Auto-tagging** - Fill empty tags with AI
2. **Better explanations** - Generate detailed descriptions
3. **Metadata extraction** - Extract tables, columns, operations
4. **Basic recommendations** - "Similar snippets" feature

### Medium Term (2-3 weeks)
1. **Vector embeddings** - Enable semantic search
2. **Natural language search** - "Find queries about patient wait times"
3. **Query construction** - Build queries from descriptions
4. **Optimization suggestions** - AI-powered improvements

### Long Term (1-2 months)
1. **Full NL-to-SQL** - Convert questions to queries
2. **Usage learning** - Adaptive recommendations
3. **Template library** - Auto-generated patterns
4. **Collaborative filtering** - Learn from all users

---

## 🛠️ Technical Architecture

### Database Schema Enhancements
```sql
-- Add vector search capability
CREATE EXTENSION IF NOT EXISTS vector;

ALTER TABLE snippets ADD COLUMN embedding vector(1536);
CREATE INDEX ON snippets USING ivfflat (embedding vector_cosine_ops);

-- Add usage tracking
CREATE TABLE snippet_usage (
  id UUID PRIMARY KEY,
  snippet_id TEXT REFERENCES snippets(id),
  user_id TEXT,
  action TEXT,
  context JSONB,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Add AI metadata
ALTER TABLE snippets ADD COLUMN ai_metadata JSONB;
-- Structure: {
--   "extracted_tables": [...],
--   "operations": [...],
--   "business_domain": [...],
--   "auto_tags": [...]
-- }
```

### API Endpoints
```typescript
// Semantic search
GET /api/ai/search?query=natural+language+query

// Query construction
POST /api/ai/construct-query
Body: { question, context }

// Recommendations
GET /api/ai/recommend/:snippetId

// Optimization
POST /api/ai/optimize
Body: { query }

// Auto-tag
POST /api/ai/tag/:snippetId

// Explain
GET /api/ai/explain/:snippetId
```

### AI Service Architecture
```
┌─────────────────────────────────────────┐
│         Frontend (Next.js)              │
│  - Natural language search              │
│  - Query builder UI                     │
│  - Recommendation display               │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│      API Layer (Next.js API Routes)    │
│  - Request validation                   │
│  - Rate limiting                        │
│  - Response formatting                  │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│        AI Service (Python)              │
│  ┌─────────────────────────────────┐   │
│  │  Embedding Generator            │   │
│  │  - OpenAI API integration       │   │
│  │  - Batch processing             │   │
│  │  - Caching                      │   │
│  └─────────────────────────────────┘   │
│  ┌─────────────────────────────────┐   │
│  │  Query Constructor              │   │
│  │  - Intent classification        │   │
│  │  - Entity extraction            │   │
│  │  - Pattern matching             │   │
│  │  - Query composition            │   │
│  └─────────────────────────────────┘   │
│  ┌─────────────────────────────────┐   │
│  │  Recommendation Engine          │   │
│  │  - Similarity search            │   │
│  │  - Usage patterns               │   │
│  │  - Collaborative filtering      │   │
│  └─────────────────────────────────┘   │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│     PostgreSQL + pgvector               │
│  - Snippets with embeddings             │
│  - Usage tracking                       │
│  - Metadata indexes                     │
└─────────────────────────────────────────┘
```

---

## 💰 Cost-Benefit Analysis

### Costs
1. **OpenAI API**: ~$0.0001 per embedding (180 snippets = $0.02)
2. **Development Time**: 2-4 weeks
3. **Infrastructure**: pgvector extension (free)
4. **Ongoing**: ~$10-50/month for API calls

### Benefits
1. **Time Savings**: 50-80% faster query development
2. **Quality**: 30-50% fewer errors
3. **Accessibility**: Non-SQL users can query
4. **Knowledge Capture**: Institutional knowledge preserved
5. **ROI**: 10-20x return on investment

---

## 🎯 Recommended Starting Point

### Phase 1A: Quick Wins (1 week)
**Goal**: Immediate value with minimal effort

1. **Auto-tag all 180 snippets** (1 day)
   ```python
   # Use GPT-4 to tag all snippets
   for snippet in snippets:
       tags = gpt4_extract_tags(snippet.content)
       update_snippet_tags(snippet.id, tags)
   ```

2. **Generate better explanations** (1 day)
   ```python
   # Replace generic "Data retrieval query"
   for snippet in snippets:
       explanation = gpt4_explain(snippet.content)
       update_snippet_explanation(snippet.id, explanation)
   ```

3. **Extract metadata** (2 days)
   ```python
   # Extract tables, operations, patterns
   for snippet in snippets:
       metadata = extract_advanced_metadata(snippet.content)
       update_snippet_metadata(snippet.id, metadata)
   ```

4. **Basic similarity search** (2 days)
   ```python
   # Find similar snippets by metadata overlap
   def find_similar(snippet_id):
       snippet = get_snippet(snippet_id)
       return find_by_metadata_similarity(snippet.metadata)
   ```

**Deliverables**:
- ✅ All snippets have meaningful tags
- ✅ All snippets have detailed explanations
- ✅ Rich metadata for better search
- ✅ "Similar snippets" feature

**Estimated Impact**: 3-5x better search results

---

## 📝 Sample Implementation

### Auto-Tagging Script
```python
#!/usr/bin/env python3
"""
Auto-tag all snippets using GPT-4
"""

import openai
from prisma import Prisma

async def tag_snippet(snippet_id: str, content: str) -> list[str]:
    """Use GPT-4 to extract tags from SQL snippet"""
    
    prompt = f"""Analyze this SQL query and extract relevant tags.
    
SQL Query:
{content}

Extract tags in these categories:
- Technical patterns (e.g., window-function, CTE, subquery)
- Operations (e.g., aggregation, join, filtering)
- Business domain (e.g., patient-data, medications, billing)
- Data sources (e.g., epic, clarity)
- Complexity (e.g., simple, intermediate, advanced)

Return only a JSON array of tags, no explanation.
Example: ["window-function", "patient-data", "aggregation", "intermediate"]
"""
    
    response = await openai.ChatCompletion.acreate(
        model="gpt-4",
        messages=[{"role": "user", "content": prompt}],
        temperature=0.3
    )
    
    tags_json = response.choices[0].message.content
    return json.loads(tags_json)

async def main():
    prisma = Prisma()
    await prisma.connect()
    
    snippets = await prisma.snippets.find_many()
    
    for i, snippet in enumerate(snippets, 1):
        print(f"Tagging snippet {i}/{len(snippets)}: {snippet.id}")
        
        tags = await tag_snippet(snippet.id, snippet.content)
        
        # Update snippet with tags
        await prisma.snippets.update(
            where={"id": snippet.id},
            data={"aiAnalysis": {"tags": tags}}
        )
        
        print(f"  Tags: {', '.join(tags)}")
    
    await prisma.disconnect()
    print(f"\n✅ Tagged {len(snippets)} snippets")

if __name__ == "__main__":
    import asyncio
    asyncio.run(main())
```

---

## 🎓 Key Insights

### Current Strengths
1. ✅ **180 real snippets** - Good training data
2. ✅ **Metadata structure** - Ready for enhancement
3. ✅ **Repair history** - Shows quality improvement
4. ✅ **Confidence scores** - Can weight results

### Biggest Opportunities
1. 🚀 **Semantic search** - 10x better than keyword search
2. 🚀 **NL-to-SQL** - Democratizes data access
3. 🚀 **Auto-tagging** - Fills metadata gaps
4. 🚀 **Pattern learning** - Captures institutional knowledge

### Quick Wins
1. ⚡ Auto-tag all snippets (1 day, huge impact)
2. ⚡ Better explanations (1 day, better UX)
3. ⚡ Metadata extraction (2 days, better search)
4. ⚡ Similar snippets (2 days, discovery)

---

## 🎯 Recommendation

**Start with Phase 1A (Quick Wins)** - 1 week effort for 3-5x improvement

Then evaluate:
- If users love it → Proceed to semantic search
- If query construction is needed → Build NL-to-SQL
- If discovery is key → Focus on recommendations

**Expected Timeline**:
- Week 1: Quick wins (auto-tag, explain, metadata)
- Week 2-3: Semantic search (embeddings, similarity)
- Week 4-5: Query construction (NL-to-SQL)
- Week 6+: Advanced features (learning, optimization)

**Total Investment**: 6-8 weeks for full AI-powered system

**Expected ROI**: 10-20x (time savings + quality improvement + accessibility)

---

**Status**: Ready to implement  
**Next Step**: Approve Phase 1A and begin auto-tagging  
**Estimated Impact**: Transform from basic search to intelligent assistant
