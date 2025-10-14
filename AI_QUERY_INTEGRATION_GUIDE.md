# 🤖 AI-Driven Query Integration Guide

## How Snippets Power AI Query Generation

The Healthcare EHR T-SQL Snippet Librarian creates a structured knowledge base that AI systems can leverage to generate intelligent, context-aware SQL queries. Here's how the snippets get utilized:

## 🔍 Snippet Structure & AI Accessibility

### Snippet Data Model
```typescript
interface SnippetData {
  id: string
  title: string                    // "[CTE: ED Cohort]", "[Pivot: Labs Core]"
  description: string              // When and how to use
  content: string                  // Copy-ready SQL block
  primaryCategory: string          // "ED Cohort CTE", "Lab Results", etc.
  complexity: string               // "Simple", "Moderate", "Complex"
  analysisResult: {
    assumptions: string[]          // ["site_id = 3050047", "component_id = 1557977"]
    sqlElements: {
      tables: string[]             // ["PAT_ENC", "ORDER_RESULTS"]
      functions: string[]          // ["COALESCE", "DATEDIFF"]
      keywords: string[]           // ["SELECT", "JOIN", "WHERE"]
    }
  }
}
```

## 🎯 AI Query Generation Patterns

### 1. **Context-Aware Assembly**
AI systems can query the snippet library to build complex healthcare queries:

```sql
-- AI Request: "Get ED patients with elevated lactate in last 24 hours"

-- Step 1: AI identifies relevant snippets
-- - "[CTE: ED Cohort]" for patient identification
-- - "[Lab Results: Core Values]" for lactate retrieval
-- - "[Time Window: 24hr]" for temporal filtering

-- Step 2: AI assembles the query
WITH cte_ed_cohort AS (
    -- From snippet: "[CTE: ED Cohort]"
    SELECT pat_enc_csn_id csn, pat_id, adt_arrival_dttm arr,
           ed_disposition_c, first_emergency_department_id
    FROM F_ED_ENCOUNTERS 
    WHERE adt_arrival_dttm >= DATEADD(hour, -24, GETDATE())
      AND first_emergency_department_id = @SiteId
),
cte_lactate_results AS (
    -- From snippet: "[Lab Results: Core Values]" 
    SELECT csn, result_val, result_time
    FROM ORDER_RESULTS r
    JOIN ORDER_PROC p ON r.order_proc_id = p.order_proc_id
    WHERE component_id = 1557977 -- Lactate
      AND result_time >= DATEADD(hour, -24, GETDATE())
      AND ISNUMERIC(result_val) = 1
      AND CAST(result_val AS FLOAT) > 2.0 -- Elevated threshold
)
-- Step 3: AI combines snippets with business logic
SELECT e.csn, e.pat_id, e.arr, l.result_val lactate_value, l.result_time
FROM cte_ed_cohort e
JOIN cte_lactate_results l ON e.csn = l.csn
ORDER BY l.result_val DESC, e.arr DESC
```

### 2. **Semantic Query Matching**
The AI uses natural language processing to match user requests to snippet categories:

```typescript
// AI Processing Pipeline
const queryIntent = await analyzeUserRequest("sepsis risk patients")
// Returns: {
//   domain: "clinical",
//   function: "risk_assessment", 
//   dataTypes: ["vitals", "labs"],
//   temporal: "real_time"
// }

const relevantSnippets = await searchSnippets({
  categories: ["Sepsis Scoring", "Vital Signs", "Lab Results"],
  complexity: ["Moderate", "Complex"],
  tags: ["SIRS", "qSOFA", "lactate", "temperature"]
})
```

### 3. **Dynamic Parameter Substitution**
AI systems can intelligently replace placeholder values based on context:

```sql
-- Original snippet with placeholders
SELECT * FROM F_ED_ENCOUNTERS 
WHERE adt_arrival_dttm >= @StartDt 
  AND adt_arrival_dttm < @EndDt
  AND first_emergency_department_id = @SiteId

-- AI-generated with context-aware parameters
SELECT * FROM F_ED_ENCOUNTERS 
WHERE adt_arrival_dttm >= '2024-01-01 00:00:00'
  AND adt_arrival_dttm < '2024-01-02 00:00:00'  
  AND first_emergency_department_id = 3050047 -- Main Campus ED
```

## 🧠 Advanced AI Integration Patterns

### Multi-Snippet Orchestration
AI can combine multiple snippets to create comprehensive analytics:

```sql
-- AI Request: "Create sepsis dashboard for ICU transfers"

-- Combines 4 snippets:
-- 1. "[CTE: ICU Transfers]" - Patient movement tracking
-- 2. "[Sepsis V2: Risk Scoring]" - SIRS/qSOFA calculation  
-- 3. "[Vitals: Trending]" - Vital sign patterns
-- 4. "[Labs: Sepsis Panel]" - Lactate, WBC, cultures

WITH icu_transfers AS (
    -- Snippet 1: ICU transfer identification
    SELECT DISTINCT t.pat_enc_csn_id csn, t.pat_id, 
           t.transfer_in_dttm, t.department_id
    FROM TRANSFERS t
    WHERE t.department_id IN (SELECT department_id FROM DEPARTMENTS 
                             WHERE department_name LIKE '%ICU%')
      AND t.transfer_in_dttm >= DATEADD(day, -7, GETDATE())
),
sepsis_scores AS (
    -- Snippet 2: Real-time sepsis scoring
    SELECT csn, pat_id,
           CASE WHEN temp > 38.0 OR temp < 36.0 THEN 1 ELSE 0 END temp_abnormal,
           CASE WHEN hr > 90 THEN 1 ELSE 0 END hr_elevated,
           CASE WHEN rr > 20 THEN 1 ELSE 0 END rr_elevated,
           CASE WHEN wbc > 12000 OR wbc < 4000 THEN 1 ELSE 0 END wbc_abnormal,
           -- qSOFA components
           CASE WHEN sbp < 100 THEN 1 ELSE 0 END qsofa_sbp,
           CASE WHEN rr >= 22 THEN 1 ELSE 0 END qsofa_rr,
           CASE WHEN gcs < 15 THEN 1 ELSE 0 END qsofa_gcs
    FROM VITALS v JOIN LABS l ON v.csn = l.csn
    WHERE v.recorded_time >= DATEADD(hour, -6, GETDATE())
),
trending_vitals AS (
    -- Snippet 3: Vital sign trending
    SELECT csn, 
           AVG(temp) avg_temp, MAX(temp) max_temp,
           AVG(hr) avg_hr, MAX(hr) max_hr,
           AVG(sbp) avg_sbp, MIN(sbp) min_sbp,
           COUNT(*) vital_count
    FROM VITALS 
    WHERE recorded_time >= DATEADD(hour, -12, GETDATE())
    GROUP BY csn
),
sepsis_labs AS (
    -- Snippet 4: Sepsis-specific lab panel
    SELECT csn,
           MAX(CASE WHEN component_id = 1557977 THEN result_val END) lactate,
           MAX(CASE WHEN component_id = 1001 THEN result_val END) wbc,
           MAX(CASE WHEN component_id = 3040994 THEN result_val END) procalcitonin
    FROM ORDER_RESULTS r
    JOIN ORDER_PROC p ON r.order_proc_id = p.order_proc_id
    WHERE component_id IN (1557977, 1001, 3040994) -- Lactate, WBC, PCT
      AND result_time >= DATEADD(hour, -24, GETDATE())
    GROUP BY csn
)
-- Final dashboard query combining all snippets
SELECT i.csn, i.pat_id, i.transfer_in_dttm,
       -- Sepsis risk scores
       (s.temp_abnormal + s.hr_elevated + s.rr_elevated + s.wbc_abnormal) sirs_score,
       (s.qsofa_sbp + s.qsofa_rr + s.qsofa_gcs) qsofa_score,
       -- Vital trends
       t.avg_temp, t.max_temp, t.avg_hr, t.max_hr, t.min_sbp,
       -- Lab values
       l.lactate, l.wbc, l.procalcitonin,
       -- Risk stratification
       CASE 
           WHEN l.lactate > 4.0 OR (s.qsofa_sbp + s.qsofa_rr + s.qsofa_gcs) >= 2 
           THEN 'HIGH RISK'
           WHEN l.lactate > 2.0 OR (s.temp_abnormal + s.hr_elevated + s.rr_elevated + s.wbc_abnormal) >= 2
           THEN 'MODERATE RISK'
           ELSE 'LOW RISK'
       END risk_category
FROM icu_transfers i
LEFT JOIN sepsis_scores s ON i.csn = s.csn
LEFT JOIN trending_vitals t ON i.csn = t.csn  
LEFT JOIN sepsis_labs l ON i.csn = l.csn
ORDER BY 
    CASE WHEN l.lactate > 4.0 THEN 1
         WHEN (s.qsofa_sbp + s.qsofa_rr + s.qsofa_gcs) >= 2 THEN 2
         ELSE 3 END,
    l.lactate DESC, i.transfer_in_dttm DESC
```

## 🎯 Healthcare-Specific AI Use Cases

### Clinical Decision Support
```sql
-- AI Request: "Alert me to patients needing sepsis bundle interventions"

-- AI combines snippets for real-time clinical alerts
SELECT p.pat_id, p.pat_name, e.csn,
       s.sirs_score, s.qsofa_score, s.lactate_value,
       -- Time-sensitive interventions
       CASE WHEN s.lactate_value > 4.0 AND b.blood_cultures IS NULL 
            THEN 'URGENT: Blood cultures needed'
            WHEN s.lactate_value > 2.0 AND b.antibiotics IS NULL
            THEN 'Consider empiric antibiotics'
            WHEN s.qsofa_score >= 2 AND v.fluid_bolus IS NULL
            THEN 'Consider fluid resuscitation'
       END intervention_alert,
       -- Bundle compliance tracking
       CASE WHEN b.blood_cultures IS NOT NULL 
                 AND b.antibiotics IS NOT NULL 
                 AND b.lactate_recheck IS NOT NULL
            THEN 'COMPLIANT' 
            ELSE 'INCOMPLETE' 
       END bundle_status
FROM PATIENTS p
JOIN ED_ENCOUNTERS e ON p.pat_id = e.pat_id
JOIN sepsis_risk_view s ON e.csn = s.csn
LEFT JOIN sepsis_bundle_tracking b ON e.csn = b.csn
LEFT JOIN fluid_management v ON e.csn = v.csn
WHERE s.risk_category IN ('HIGH RISK', 'MODERATE RISK')
  AND e.ed_disposition_c IS NULL -- Still in ED
ORDER BY s.lactate_value DESC, s.qsofa_score DESC
```

### Quality Metrics & Reporting
```sql
-- AI Request: "Generate monthly sepsis quality dashboard"

-- AI orchestrates multiple snippets for comprehensive reporting
WITH monthly_sepsis_cases AS (
    SELECT csn, pat_id, arrival_dttm, disposition_dttm,
           sepsis_onset_time, bundle_start_time,
           DATEDIFF(minute, sepsis_onset_time, bundle_start_time) bundle_delay_min
    FROM sepsis_registry 
    WHERE arrival_dttm >= DATEADD(month, -1, GETDATE())
),
bundle_compliance AS (
    SELECT csn,
           CASE WHEN blood_culture_time <= DATEADD(hour, 1, sepsis_onset_time) 
                THEN 1 ELSE 0 END cultures_timely,
           CASE WHEN antibiotic_time <= DATEADD(hour, 1, sepsis_onset_time)
                THEN 1 ELSE 0 END antibiotics_timely,
           CASE WHEN lactate_recheck_time <= DATEADD(hour, 6, sepsis_onset_time)
                THEN 1 ELSE 0 END lactate_timely
    FROM sepsis_bundle_tracking
),
outcome_metrics AS (
    SELECT csn,
           CASE WHEN disposition_c = 'Deceased' THEN 1 ELSE 0 END mortality,
           DATEDIFF(day, arrival_dttm, discharge_dttm) length_of_stay,
           CASE WHEN readmit_30_day = 'Y' THEN 1 ELSE 0 END readmission_30d
    FROM patient_outcomes
)
-- Quality dashboard summary
SELECT 
    COUNT(*) total_sepsis_cases,
    AVG(CAST(c.cultures_timely AS FLOAT)) * 100 cultures_compliance_pct,
    AVG(CAST(c.antibiotics_timely AS FLOAT)) * 100 antibiotics_compliance_pct,
    AVG(CAST(c.lactate_timely AS FLOAT)) * 100 lactate_compliance_pct,
    AVG(CAST(o.mortality AS FLOAT)) * 100 mortality_rate_pct,
    AVG(CAST(o.length_of_stay AS FLOAT)) avg_los_days,
    AVG(CAST(o.readmission_30d AS FLOAT)) * 100 readmission_rate_pct,
    AVG(CAST(s.bundle_delay_min AS FLOAT)) avg_bundle_delay_min
FROM monthly_sepsis_cases s
LEFT JOIN bundle_compliance c ON s.csn = c.csn
LEFT JOIN outcome_metrics o ON s.csn = o.csn
```

## 🔄 Real-Time AI Query Optimization

### Performance-Aware Assembly
The AI system considers snippet complexity and performance characteristics:

```typescript
// AI Query Optimization Logic
const optimizeQuery = async (userRequest: string) => {
  const snippets = await findRelevantSnippets(userRequest)
  
  // Performance scoring
  const scoredSnippets = snippets.map(snippet => ({
    ...snippet,
    performanceScore: calculatePerformanceScore({
      joinComplexity: snippet.analysisResult.joinCount,
      estimatedRows: snippet.analysisResult.estimatedRows,
      indexRequirements: snippet.analysisResult.indexHints
    })
  }))
  
  // Prefer lightweight snippets for real-time queries
  if (userRequest.includes('real-time') || userRequest.includes('alert')) {
    return scoredSnippets
      .filter(s => s.performanceScore > 0.7)
      .sort((a, b) => b.performanceScore - a.performanceScore)
  }
  
  // Allow complex snippets for analytical queries
  return scoredSnippets.sort((a, b) => b.relevanceScore - a.relevanceScore)
}
```

### Adaptive Learning
The system learns from usage patterns to improve recommendations:

```sql
-- Track snippet usage and success rates
INSERT INTO snippet_usage_analytics (
    snippet_id, user_query, execution_time, 
    result_count, user_rating, usage_context
) VALUES (
    'cte_ed_cohort_v2', 
    'ED patients last 24 hours',
    1250, -- ms
    847,  -- result count
    5,    -- user rating 1-5
    'dashboard_refresh'
)
```

## 🚀 Integration Architecture

### API Endpoints for AI Systems
```typescript
// RESTful API for AI query generation
POST /api/ai/generate-query
{
  "request": "Show me sepsis patients with elevated lactate",
  "context": {
    "department": "emergency",
    "timeframe": "last_24_hours",
    "priority": "high"
  },
  "preferences": {
    "performance": "optimized",
    "format": "executable_sql"
  }
}

// Response with assembled query
{
  "query": "WITH cte_ed_cohort AS (...)",
  "snippets_used": [
    {"id": "ed_cohort_v2", "title": "[CTE: ED Cohort]"},
    {"id": "sepsis_scoring", "title": "[Sepsis V2: Risk Scoring]"}
  ],
  "performance_estimate": {
    "execution_time_ms": 1200,
    "estimated_rows": 150,
    "resource_tier": "standard"
  },
  "usage_tips": [
    "Ensure proper indexing on pat_enc_csn_id",
    "Consider date range limits for large datasets"
  ]
}
```

This AI integration guide demonstrates how the snippet library becomes a powerful foundation for intelligent healthcare analytics, enabling AI systems to generate contextually appropriate, performance-optimized SQL queries for clinical decision support and quality improvement initiatives.
-- AI assembles from snippets:

-- From "[CTE: ED Cohort]" snippet
WITH cte_ed_cohort AS (
  SELECT pat_enc_csn_id csn, pat_id, adt_arrival_dttm arr,
         ed_disposition_c, first_emergency_department_id
  FROM F_ED_ENCOUNTERS 
  WHERE adt_arrival_dttm >= @StartDt AND adt_arrival_dttm < @EndDt
    AND first_emergency_department_id = @SiteId
)

-- From "[Lab Results: Lactate Max]" snippet  
, cte_lactate AS (
  SELECT csn, MAX(CAST(ord_value AS FLOAT)) max_lactate
  FROM ORDER_RESULTS orr
  WHERE component_id = @LactateComponentId  -- 1557977
    AND result_time >= @StartDt
    AND future_or_stand IS NULL
  GROUP BY csn
)

-- From "[Final Assembler Pattern]" snippet
SELECT ed.csn, ed.pat_id, ed.arr, lac.max_lactate
FROM cte_ed_cohort ed
LEFT JOIN cte_lactate lac ON ed.csn = lac.csn
WHERE lac.max_lactate > @ElevatedThreshold  -- 2.0
ORDER BY ed.arr DESC
```

### 2. **Parameter Intelligence**
AI can substitute parameters based on snippet assumptions:

```typescript
// AI processes snippet assumptions
const snippet = {
  title: "[Lab Results: Core Panel]",
  assumptions: [
    "component_id '1557977' = Lactate",
    "component_id '1558001' = WBC", 
    "component_id '1558002' = Hemoglobin"
  ]
}

// AI generates parameter mapping
const parameters = {
  "@LactateId": "1557977",
  "@WBCId": "1558001", 
  "@HemoglobinId": "1558002",
  "@SiteId": "3050047"  // From ED Cohort assumptions
}
```

### 3. **Complexity-Based Selection**
AI chooses appropriate snippets based on query complexity:

```typescript
// Simple query: Use basic snippets
if (queryComplexity === "Simple") {
  snippets = await searchSnippets({
    complexity: "Simple",
    category: "Demographics"
  })
}

// Complex analytics: Combine multiple advanced snippets
if (queryComplexity === "Complex") {
  snippets = await searchSnippets({
    complexity: ["Moderate", "Complex"],
    category: ["Sepsis V2 Buckets", "DI/Sepsis Scoring"]
  })
}
```

## 🏥 Healthcare-Specific AI Applications

### 1. **Clinical Decision Support**
```sql
-- AI Request: "Identify sepsis risk patients in ED"
-- Combines snippets: ED Cohort + Vitals + Lab Results + Sepsis Scoring

-- Generated query uses 4 snippet categories:
-- 1. "[CTE: ED Cohort]" - Base patient population
-- 2. "[Flowsheet: Vitals Latest]" - HR, BP, Temp, SpO2
-- 3. "[Lab Results: Sepsis Panel]" - WBC, Lactate, Procalcitonin  
-- 4. "[DI/Sepsis Scoring]" - Risk stratification algorithms
```

### 2. **Quality Metrics Automation**
```sql
-- AI Request: "Generate monthly ED quality dashboard"
-- Assembles from snippets: ED Cohort + Disposition + LOS + Readmissions

SELECT 
  COUNT(*) total_visits,
  AVG(DATEDIFF(MINUTE, arr, dep)) avg_los_minutes,
  COUNT(CASE WHEN ed_disposition_c IN ('3','10') THEN 1 END) admissions,
  -- Uses "[Readmission: 30-Day]" snippet logic
  COUNT(CASE WHEN readmit_30d = 1 THEN 1 END) readmissions_30d
FROM cte_ed_cohort ed
LEFT JOIN cte_readmissions r ON ed.pat_id = r.pat_id
```

### 3. **Research Query Generation**
```sql
-- AI Request: "Cohort study: Cardiac arrest outcomes by response time"
-- Uses snippets: ED Cohort + Diagnosis Codes + RRT Events + Demographics

-- AI identifies relevant snippets by searching:
-- - category: "RRT/Code Events" 
-- - assumptions: ["dx_code LIKE 'I46%'", "cardiac arrest"]
-- - complexity: "Complex"
```

## 🔧 Technical Integration Methods

### 1. **REST API Integration**
```typescript
// AI system queries snippet library
const response = await fetch('/api/snippets/search', {
  method: 'POST',
  body: JSON.stringify({
    searchTerm: "emergency department cohort",
    category: "ED Cohort CTE",
    complexity: ["Simple", "Moderate"]
  })
})

const snippets = await response.json()
// AI assembles query from returned snippets
```

### 2. **Vector Similarity Search**
```typescript
// AI uses semantic search to find relevant snippets
const similarSnippets = await vectorSearch({
  query: "patients with elevated troponin and chest pain",
  embeddings: snippet.description + snippet.content,
  threshold: 0.8,
  limit: 5
})
```

### 3. **Template-Based Generation**
```typescript
// AI fills snippet templates with context-specific parameters
const template = snippets.find(s => s.title === "[CTE: ED Cohort]")
const generatedSQL = template.content
  .replace(/@StartDt/g, "'2024-01-01'")
  .replace(/@EndDt/g, "'2024-01-31'") 
  .replace(/@SiteId/g, "'3050047'")
```

## 🎯 AI Query Workflow

### Step 1: Intent Recognition
```
User: "Show me sepsis patients from last week"
AI: Identifies intent → sepsis + temporal filter + patient cohort
```

### Step 2: Snippet Discovery
```typescript
const relevantSnippets = await Promise.all([
  searchSnippets({ category: "ED Cohort CTE" }),
  searchSnippets({ category: "DI/Sepsis Scoring" }),
  searchSnippets({ searchTerm: "sepsis" })
])
```

### Step 3: Query Assembly
```sql
-- AI combines snippets in logical order:
-- 1. Base cohort (ED patients, time filter)
-- 2. Clinical data (vitals, labs)  
-- 3. Scoring algorithms (sepsis criteria)
-- 4. Final assembly (joins, filters, output)
```

### Step 4: Parameter Substitution
```typescript
const parameters = {
  startDate: getDateRange("last week").start,
  endDate: getDateRange("last week").end,
  siteId: getCurrentSite(),
  sepsisThreshold: getSepsisThreshold()
}
```

## 📊 Advanced AI Applications

### 1. **Natural Language to SQL**
```
Input: "Find all ED patients over 65 with high lactate who were admitted"
Output: Assembled query using snippets:
- "[CTE: ED Cohort]" (age filter, admission disposition)
- "[Lab Results: Lactate Max]" (elevated lactate logic)
- "[Demographics]" (age calculation)
```

### 2. **Query Optimization Suggestions**
```typescript
// AI analyzes query performance using snippet metadata
if (snippet.complexity === "Complex" && estimatedRows > 100000) {
  suggestions.push({
    type: "index",
    snippet: "[Temp Table: ED Cohort Index]",
    reason: "Large result set detected"
  })
}
```

### 3. **Contextual Help System**
```typescript
// AI provides snippet-based suggestions
const contextualHelp = {
  currentQuery: userSQL,
  suggestedSnippets: findRelevantSnippets(userSQL),
  optimizations: analyzePerformance(userSQL),
  assumptions: extractAssumptions(userSQL)
}
```

## 🚀 Future AI Integration Possibilities

### 1. **Conversational Query Building**
- AI guides users through snippet selection
- Interactive parameter refinement
- Real-time query preview and validation

### 2. **Automated Documentation**
- AI generates query documentation from snippets used
- Explains business logic and assumptions
- Creates reproducible analysis templates

### 3. **Intelligent Query Caching**
- AI identifies reusable query patterns
- Suggests snippet creation from frequently used code
- Optimizes query execution based on snippet metadata

---

The snippet library serves as a **structured knowledge base** that enables AI systems to generate sophisticated, healthcare-specific SQL queries with proper context, assumptions, and best practices built-in.
