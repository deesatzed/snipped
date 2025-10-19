# Personal Memory Engine - Usage Examples

This document provides real-world examples of how to use the Personal Memory Engine.

## Example 1: Daily Journaling

### Scenario
You want to track your daily thoughts and identify patterns in your emotional state and productivity.

### Implementation

```typescript
// Daily journal entry
const morningEntry = {
  title: "Morning Pages - October 18, 2025",
  content: `
    Woke up at 6:30am feeling refreshed. Had a good night's sleep for once.
    
    I'm excited about the new project starting today, but also a bit nervous.
    It's a big responsibility and I want to make sure I don't let the team down.
    
    Need to remember to:
    - Break the project into smaller tasks
    - Ask for help when needed
    - Not let perfectionism slow me down (this has been a problem before)
    
    Overall feeling: 7/10 - optimistic but cautious
  `,
  sourceType: "journal",
  originalDate: "2025-10-18T06:30:00Z"
};

// Create memory
const response = await fetch('/api/memories', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify(morningEntry)
});

const result = await response.json();
console.log('Memory created:', result.memory.id);
```

### Expected AI Analysis

```json
{
  "coreInsight": "Excitement about new challenges mixed with fear of letting others down",
  "extractedPattern": "High-stakes project anxiety with self-awareness of perfectionism tendency",
  "emotionalTone": "mixed",
  "emotionalIntensity": "medium",
  "cognitiveType": "planning",
  "complexityScore": 0.72,
  "significanceScore": 0.68,
  "tags": [
    { "name": "anxiety", "category": "emotional", "confidence": 0.7 },
    { "name": "excitement", "category": "emotional", "confidence": 0.8 },
    { "name": "perfectionism", "category": "behavioral", "confidence": 0.85 },
    { "name": "self-awareness", "category": "cognitive", "confidence": 0.9 },
    { "name": "work-related", "category": "contextual", "confidence": 0.95 },
    { "name": "morning-thoughts", "category": "temporal", "confidence": 1.0 }
  ],
  "relatedPatterns": [
    {
      "patternType": "behavioral-pattern",
      "description": "Perfectionism causing project delays",
      "isNew": false,
      "frequency": 3,
      "significance": 0.8
    }
  ],
  "actionableInsights": [
    {
      "insight": "You've identified perfectionism as a recurring issue. Your plan to break tasks into smaller pieces is a proven strategy from past entries.",
      "priority": "high"
    }
  ]
}
```

## Example 2: Problem-Solving Session

### Scenario
You're working through a difficult technical problem and want to capture your thinking process.

### Implementation

```typescript
const problemSolving = {
  title: "Debugging the Authentication Flow",
  content: `
    Spent 3 hours debugging why users are getting logged out randomly.
    
    Initial hypothesis: Session timeout issue
    - Checked session config: 30 min timeout seems reasonable
    - Tested: Users getting logged out after 5 minutes, not 30
    
    Second hypothesis: Token refresh failing
    - Added logging to token refresh endpoint
    - Found it! The refresh token was being invalidated on every request
    - Root cause: Race condition in the token validation middleware
    
    Solution: Added mutex lock to prevent concurrent token validations
    
    Lessons learned:
    1. Always add logging before assuming the problem
    2. Race conditions are sneaky - look for concurrent operations
    3. Test edge cases (multiple tabs, rapid requests)
    
    Feeling: Frustrated during debugging, but satisfied with the solution.
    This is similar to the cache invalidation bug I solved last month.
  `,
  sourceType: "note",
  originalDate: "2025-10-18T15:45:00Z"
};
```

### Expected AI Analysis

```json
{
  "coreInsight": "Systematic debugging approach: hypothesis → test → refine → solve",
  "extractedPattern": "Methodical problem-solving with emphasis on logging and edge cases",
  "emotionalTone": "frustration",
  "emotionalIntensity": "medium",
  "cognitiveType": "problem-solving",
  "complexityScore": 0.85,
  "significanceScore": 0.75,
  "tags": [
    { "name": "problem-solving", "category": "cognitive" },
    { "name": "technical", "category": "contextual" },
    { "name": "frustration", "category": "emotional" },
    { "name": "learning", "category": "cognitive" },
    { "name": "breakthrough", "category": "cognitive" }
  ],
  "connections": [
    {
      "type": "correlates-with",
      "description": "Similar debugging pattern used in previous cache invalidation issue"
    }
  ]
}
```

## Example 3: Relationship Reflection

### Scenario
You want to understand patterns in your personal relationships.

### Implementation

```typescript
const relationshipReflection = {
  title: "Conversation with Sarah",
  content: `
    Had a difficult conversation with Sarah today about boundaries.
    
    She asked me to help with her project this weekend, but I already had plans.
    I said yes anyway, even though I didn't want to. Then felt resentful about it.
    
    This is the third time this month I've said yes when I wanted to say no.
    Why do I keep doing this?
    
    I think I'm afraid of disappointing people or being seen as unhelpful.
    But by saying yes to everything, I'm disappointing myself and building resentment.
    
    Need to practice: "I'd love to help, but I'm not available this weekend. Can we find another time?"
    
    This is hard. But I know it's important.
  `,
  sourceType: "journal",
  originalDate: "2025-10-18T20:30:00Z"
};
```

### Expected AI Analysis

```json
{
  "coreInsight": "People-pleasing behavior leads to resentment and self-neglect",
  "extractedPattern": "Difficulty setting boundaries due to fear of disappointing others",
  "emotionalTone": "frustration",
  "emotionalIntensity": "high",
  "cognitiveType": "self-awareness",
  "complexityScore": 0.88,
  "significanceScore": 0.92,
  "tags": [
    { "name": "people-pleasing", "category": "behavioral" },
    { "name": "boundary-setting", "category": "behavioral" },
    { "name": "self-awareness", "category": "cognitive" },
    { "name": "relationship-focused", "category": "contextual" },
    { "name": "personal-growth", "category": "contextual" }
  ],
  "relatedPatterns": [
    {
      "patternType": "behavioral-pattern",
      "description": "Saying yes when wanting to say no, leading to resentment",
      "isNew": false,
      "frequency": 3,
      "significance": 0.9
    }
  ],
  "actionableInsights": [
    {
      "insight": "This is the third occurrence of this pattern this month. Your self-awareness is growing, and you've identified a specific script to practice. Consider role-playing this with a trusted friend.",
      "priority": "high"
    }
  ]
}
```

## Example 4: Creative Insight

### Scenario
You have a creative breakthrough and want to capture it.

### Implementation

```typescript
const creativeInsight = {
  title: "Product Idea: Memory Pattern Visualization",
  content: `
    Just had an idea while walking: What if we could visualize memory patterns as a network graph?
    
    Each memory is a node, patterns are clusters, and connections show relationships.
    - Size of node = significance score
    - Color = emotional tone
    - Connections = pattern relationships
    
    This would make it easy to see:
    - Which patterns are most central to your thinking
    - How patterns connect and influence each other
    - Temporal evolution (animate over time)
    
    Similar to how neurons connect in the brain!
    
    Next steps:
    - Sketch out the UI
    - Research graph visualization libraries (D3.js? Cytoscape?)
    - Build a prototype with sample data
    
    Feeling: Excited and energized. This is the kind of creative problem I love solving.
  `,
  sourceType: "note",
  originalDate: "2025-10-18T17:15:00Z"
};
```

### Expected AI Analysis

```json
{
  "coreInsight": "Visual metaphors (network graphs) can make abstract patterns tangible",
  "extractedPattern": "Creative insights emerge during solitary activities (walking)",
  "emotionalTone": "excitement",
  "emotionalIntensity": "high",
  "cognitiveType": "creative-insight",
  "complexityScore": 0.78,
  "significanceScore": 0.82,
  "tags": [
    { "name": "creative-insight", "category": "cognitive" },
    { "name": "excitement", "category": "emotional" },
    { "name": "creative-project", "category": "contextual" },
    { "name": "visualization", "category": "contextual" },
    { "name": "solitude-reflection", "category": "temporal" }
  ],
  "connections": [
    {
      "type": "correlates-with",
      "description": "Creative breakthroughs often occur during walks or solitary activities"
    }
  ]
}
```

## Example 5: Generating Insights

### Scenario
After a month of journaling, you want to see what patterns have emerged.

### Implementation

```typescript
// Generate insights for the past month
const response = await fetch('/api/memories/insights?timeframe=last-month');
const insights = await response.json();

console.log('Generated insights:', insights);
```

### Expected Output

```json
{
  "insights": [
    {
      "title": "Perfectionism Pattern Decreasing - 40% Reduction",
      "description": "Over the past month, mentions of perfectionism-related anxiety have decreased from 8 occurrences to 5. This coincides with your adoption of the 'break tasks into smaller pieces' strategy.",
      "insightType": "trend",
      "significance": 0.85,
      "actionable": true,
      "priority": "high",
      "timeframe": {
        "start": "2025-09-18",
        "end": "2025-10-18",
        "duration": "1 month"
      },
      "supportingData": {
        "patternCount": 1,
        "memoryCount": 13,
        "frequency": "weekly",
        "trend": "decreasing",
        "changePercent": -37.5
      },
      "recommendations": [
        {
          "action": "Document your task-breaking strategy in detail so you can replicate this success",
          "rationale": "This approach is working - capturing it ensures you maintain progress",
          "difficulty": "easy",
          "expectedImpact": "high"
        }
      ]
    },
    {
      "title": "Creative Breakthroughs Follow Solitude",
      "description": "Analysis shows that 90% of your creative insights occur within 24 hours of solitary activities (walks, quiet mornings). This pattern has been consistent all month.",
      "insightType": "connection",
      "significance": 0.92,
      "actionable": true,
      "priority": "high",
      "recommendations": [
        {
          "action": "Schedule regular 'thinking walks' in your calendar",
          "rationale": "Your data shows solitude is a reliable creativity trigger",
          "difficulty": "easy",
          "expectedImpact": "high"
        }
      ]
    },
    {
      "title": "Boundary-Setting Challenge Emerging",
      "description": "You've mentioned difficulty saying 'no' 3 times this month, up from 0 last month. This pattern is associated with increased frustration and resentment.",
      "insightType": "warning",
      "significance": 0.88,
      "actionable": true,
      "priority": "high",
      "recommendations": [
        {
          "action": "Practice your boundary-setting script with a trusted friend",
          "rationale": "You've identified the issue and a solution - practice will build confidence",
          "difficulty": "medium",
          "expectedImpact": "high"
        }
      ]
    }
  ]
}
```

## Example 6: Searching Memories

### Scenario
You want to find all memories related to a specific topic or emotion.

### Implementation

```typescript
// Search by emotional tone
const anxietyMemories = await fetch('/api/memories?emotionalTone=anxiety');

// Search by tags
const workMemories = await fetch('/api/memories?tags=work-related,problem-solving');

// Search by date range
const lastWeek = await fetch('/api/memories?startDate=2025-10-11&endDate=2025-10-18');

// Complex search
const complexSearch = await fetch(
  '/api/memories?' + new URLSearchParams({
    emotionalTone: 'anxiety',
    tags: 'work-related',
    startDate: '2025-10-01',
    sortBy: 'significance',
    sortOrder: 'desc',
    limit: '10'
  })
);
```

## Example 7: Pattern Timeline

### Scenario
You want to see how a specific pattern has evolved over time.

### Implementation

```typescript
// Get pattern timeline
const timeline = await fetch('/api/memories/patterns/timeline');

// Expected response
{
  "patterns": [
    {
      "id": "pattern-123",
      "description": "Perfectionism causing project delays",
      "timeline": [
        { "date": "2025-09-18", "frequency": 2, "significance": 0.7 },
        { "date": "2025-09-25", "frequency": 3, "significance": 0.75 },
        { "date": "2025-10-02", "frequency": 2, "significance": 0.7 },
        { "date": "2025-10-09", "frequency": 1, "significance": 0.6 },
        { "date": "2025-10-16", "frequency": 1, "significance": 0.5 }
      ],
      "trend": "decreasing",
      "changePercent": -50.0
    }
  ]
}
```

## Example 8: Batch Import

### Scenario
You have existing journal entries you want to import.

### Implementation

```typescript
// Import from JSON file
const journalEntries = [
  {
    title: "Entry 1",
    content: "...",
    sourceType: "journal",
    originalDate: "2025-10-01T08:00:00Z"
  },
  {
    title: "Entry 2",
    content: "...",
    sourceType: "journal",
    originalDate: "2025-10-02T08:00:00Z"
  },
  // ... more entries
];

// Import in batches
for (const entry of journalEntries) {
  await fetch('/api/memories', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(entry)
  });
  
  // Small delay to avoid rate limits
  await new Promise(resolve => setTimeout(resolve, 1000));
}
```

## Best Practices from Examples

### 1. Be Specific
- Include concrete details (times, names, situations)
- Describe emotions with nuance
- Note what worked and what didn't

### 2. Include Context
- Time of day matters (morning vs late night thoughts)
- Situational context (work, personal, creative)
- Previous attempts or patterns

### 3. Reflect Honestly
- Acknowledge difficult emotions
- Note patterns you're noticing
- Include self-awareness moments

### 4. Capture Insights Immediately
- Creative ideas fade quickly
- Emotional states change
- Details get forgotten

### 5. Review Regularly
- Weekly: Check new patterns
- Monthly: Generate insights
- Quarterly: Look for long-term trends

## Integration Examples

### With Calendar
```typescript
// After a meeting, capture key insights
const meetingInsight = {
  title: `Meeting: ${calendarEvent.title}`,
  content: `Key insights from meeting...`,
  sourceType: "meeting-notes",
  originalDate: calendarEvent.startTime
};
```

### With Task Manager
```typescript
// When completing a task, reflect on the process
const taskReflection = {
  title: `Completed: ${task.title}`,
  content: `What worked: ... What didn't: ... Next time: ...`,
  sourceType: "note",
  originalDate: task.completedAt
};
```

### With Voice Memos
```typescript
// Transcribe voice memo and analyze
const transcription = await transcribeAudio(voiceMemo);
const memory = {
  title: "Voice Note: " + new Date().toISOString(),
  content: transcription,
  sourceType: "voice-memo",
  originalDate: voiceMemo.recordedAt
};
```

## Conclusion

These examples demonstrate the versatility of the Personal Memory Engine. The key is consistency - the more you use it, the more valuable the patterns and insights become.

Start with one use case (e.g., daily journaling) and expand from there. The AI will get better at understanding your patterns as your memory library grows.
