# Personal Memory Engine - Quick Reference

**One-page guide to get started fast**

---

## 🚀 Setup (5 minutes)

```bash
# 1. Start database
docker run -d --name memory-db \
  -e POSTGRES_PASSWORD=memorypass \
  -p 5432:5432 postgres:15

# 2. Configure environment
cp .env.example .env
# Edit .env: Add OPENAI_API_KEY and DATABASE_URL

# 3. Initialize database
npx prisma db push --schema=./schemas/prisma-schema.prisma

# 4. Start server (from main app directory)
cd ../app && npm run dev
```

---

## 📝 Create Memory (API)

```bash
curl -X POST http://localhost:3000/api/memories \
  -H "Content-Type: application/json" \
  -d '{
    "title": "My First Memory",
    "content": "Today I realized that I always procrastinate when I aim for perfection. Maybe I should just start with an imperfect draft.",
    "sourceType": "journal",
    "originalDate": "2025-10-18T08:00:00Z"
  }'
```

**Response**: Memory ID + analysis status (pending → completed in ~10 seconds)

---

## 🔍 Search Memories

```bash
# All memories
curl http://localhost:3000/api/memories

# By emotion
curl http://localhost:3000/api/memories?emotionalTone=anxiety

# By date range
curl "http://localhost:3000/api/memories?startDate=2025-10-01&endDate=2025-10-31"

# By tags
curl "http://localhost:3000/api/memories?tags=work-related,perfectionism"
```

---

## 💡 Generate Insights

```bash
# Last month's insights
curl "http://localhost:3000/api/memories/insights?timeframe=last-month"

# Custom timeframe
curl "http://localhost:3000/api/memories/insights?start=2025-09-01&end=2025-10-18"
```

---

## 📊 Key Concepts

### Memory
A single entry (journal, note, transcript) with:
- Content (your thoughts)
- AI analysis (patterns, tags, scores)
- Metadata (date, source type)

### Pattern
A recurring theme across multiple memories:
- "Perfectionism causing procrastination"
- "Anxiety before presentations"
- "Creative insights during walks"

### Tag
Multi-dimensional categorization:
- **Emotional**: anxiety, joy, frustration
- **Cognitive**: problem-solving, reflection
- **Behavioral**: procrastination, perfectionism
- **Temporal**: morning-thoughts, late-night
- **Contextual**: work-related, relationship

### Insight
AI-generated observation with recommendations:
- **Trend**: "Anxiety decreased 60% this month"
- **Connection**: "Creativity follows solitude"
- **Warning**: "Stress mentions increasing"
- **Celebration**: "6-week procrastination-free streak!"

---

## 🎯 Scores Explained

**Complexity (0-1)**: How sophisticated is your thinking?
- 0.0-0.3: Simple, surface-level
- 0.4-0.6: Moderate depth
- 0.7-1.0: Deep, meta-cognitive

**Significance (0-1)**: How important is this entry?
- 0.0-0.3: Routine
- 0.4-0.6: Moderately significant
- 0.7-1.0: Breakthrough insight

**Confidence (0-1)**: How confident is the AI?
- Higher = clearer content, stronger patterns

---

## 🏷️ Common Tags

**Emotional**
- anxiety, joy, frustration, clarity, confusion, peace, excitement

**Cognitive**
- problem-solving, reflection, planning, decision-making, creative-insight, self-awareness

**Behavioral**
- procrastination-pattern, perfectionism, people-pleasing, overthinking, boundary-setting

**Temporal**
- morning-thoughts, late-night-reflection, weekend-planning

**Contextual**
- work-related, relationship-focused, health-wellness, creative-project

---

## 🛠️ Troubleshooting

**Analysis stuck on "pending"?**
```bash
# Check logs
docker logs memory-db

# Manually trigger analysis
curl -X POST http://localhost:3000/api/memories/analyze
```

**Database connection failed?**
```bash
# Test connection
psql $DATABASE_URL -c "SELECT 1"

# Reset database (WARNING: deletes data)
npx prisma db push --schema=./schemas/prisma-schema.prisma --force-reset
```

**OpenAI API errors?**
- Check API key in `.env`
- Verify GPT-5 access
- Check rate limits

---

## 📚 Documentation

- **Full Guide**: `docs/GETTING_STARTED.md`
- **Architecture**: `docs/ARCHITECTURE.md`
- **Examples**: `docs/EXAMPLES.md`
- **Roadmap**: `docs/ROADMAP.md`
- **Summary**: `PROJECT_SUMMARY.md`

---

## 💻 API Endpoints

| Method | Endpoint | Purpose |
|--------|----------|---------|
| POST | `/api/memories` | Create memory |
| GET | `/api/memories` | List/search memories |
| GET | `/api/memories/:id` | Get specific memory |
| PUT | `/api/memories/:id` | Update memory |
| DELETE | `/api/memories/:id` | Delete memory |
| GET | `/api/memories/patterns` | List patterns |
| GET | `/api/memories/insights` | Generate insights |
| GET | `/api/memories/tags` | Tag statistics |

---

## 🎨 Example Workflow

```bash
# 1. Create morning journal entry
curl -X POST http://localhost:3000/api/memories \
  -H "Content-Type: application/json" \
  -d '{"title":"Morning Pages","content":"Feeling anxious about presentation...","sourceType":"journal","originalDate":"2025-10-18T07:00:00Z"}'

# 2. Wait 10 seconds for AI analysis

# 3. Check results
curl http://localhost:3000/api/memories?limit=1

# 4. After a week, generate insights
curl "http://localhost:3000/api/memories/insights?timeframe=last-week"

# 5. Review patterns
curl http://localhost:3000/api/memories/patterns
```

---

## 🔐 Environment Variables

```env
DATABASE_URL="postgresql://user:pass@localhost:5432/memory_engine"
OPENAI_API_KEY="sk-your-key-here"
LLM_MODEL="gpt-5"
GPT5_VERBOSITY="high"
GPT5_REASONING="high"
```

---

## 🚦 Status Codes

- **200**: Success
- **201**: Created
- **400**: Bad request (validation error)
- **404**: Not found
- **500**: Server error

---

## 📈 Best Practices

1. **Write naturally** - Don't overthink structure
2. **Be specific** - Include details and emotions
3. **Write consistently** - Daily or weekly
4. **Review patterns** - Check insights regularly
5. **Act on insights** - Use recommendations

---

## 🎯 Quick Tips

- **First week**: Add 10-20 memories to see patterns
- **Tag manually**: Add custom tags if AI misses something
- **Export data**: Regular backups via API
- **Privacy**: Your data stays in your database
- **Feedback**: AI improves with more data

---

## 🆘 Need Help?

- Check `docs/` folder for detailed guides
- Review `docs/EXAMPLES.md` for use cases
- See `tests/` for code examples
- Open an issue for bugs

---

**Built with ❤️ for people who want to understand their thinking patterns**

**Last Updated**: October 18, 2025
