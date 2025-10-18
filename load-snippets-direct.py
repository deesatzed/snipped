#!/usr/bin/env python3
"""
Load processed snippets directly into PostgreSQL, bypassing Prisma.
"""

import json
import psycopg2
from psycopg2.extras import execute_values
import hashlib

# Database connection
conn = psycopg2.connect(
    host="localhost",
    port=5432,
    database="snipperdoodle",
    user="snipper",
    password="snipperpass"
)
conn.autocommit = True
cursor = conn.cursor()

print("🔄 Loading processed snippets into database...")
print("=" * 80)

# Load JSON
with open('python-agent-service/processed_snippets.json', 'r') as f:
    data = json.load(f)

snippets = data if isinstance(data, list) else data.get('snippets', [])
print(f"📊 Found {len(snippets)} snippets to load\n")

# Prepare data
loaded = 0
skipped = 0
errors = 0

for i, snippet in enumerate(snippets, 1):
    try:
        # Generate ID from hash or create new one
        snippet_id = snippet.get('hash', hashlib.sha256(snippet['original_code'].encode()).hexdigest())[:16]
        
        # Extract fields
        title = snippet.get('explanation', 'SQL Snippet')[:100]
        content = snippet.get('original_code', '')
        status = snippet.get('status', 'pending')
        is_valid = snippet.get('is_valid', False)
        category = snippet.get('category', 'general')
        
        # Map status to analysisStatus
        if is_valid:
            analysis_status = 'completed'
        elif status == 'partial':
            analysis_status = 'processing'
        else:
            analysis_status = 'pending'
        
        # Determine complexity from confidence
        confidence = snippet.get('confidence', 0.5)
        if confidence >= 0.9:
            complexity = 'low'
        elif confidence >= 0.7:
            complexity = 'medium'
        else:
            complexity = 'high'
        
        # Insert snippet
        cursor.execute("""
            INSERT INTO snippets (id, title, content, "fileName", "analysisStatus", complexity, purpose)
            VALUES (%s, %s, %s, %s, %s, %s, %s)
            ON CONFLICT (id) DO NOTHING
            RETURNING id
        """, (
            snippet_id,
            title,
            content,
            snippet.get('source_file', 'sqlSamples.sql'),
            analysis_status,
            complexity,
            category
        ))
        
        result = cursor.fetchone()
        if result:
            loaded += 1
            if i % 20 == 0:
                print(f"✅ Loaded {loaded}/{i} snippets...")
        else:
            skipped += 1
            
    except Exception as e:
        errors += 1
        if errors <= 5:  # Only show first 5 errors
            print(f"❌ Error on snippet {i}: {str(e)[:100]}")

print("\n" + "=" * 80)
print("📊 RESULTS")
print("=" * 80)
print(f"✅ Loaded:  {loaded}")
print(f"⏭️  Skipped: {skipped}")
print(f"❌ Errors:  {errors}")
print(f"📈 Total:   {len(snippets)}")

# Verify
cursor.execute("SELECT COUNT(*) FROM snippets")
total = cursor.fetchone()[0]
print(f"\n✅ Database now has {total} snippets")

# Show sample
cursor.execute("SELECT id, title, \"analysisStatus\", complexity FROM snippets LIMIT 5")
print("\n📋 Sample snippets:")
for row in cursor.fetchall():
    print(f"   - {row[1][:50]} [{row[2]}] ({row[3]})")

cursor.close()
conn.close()

print("\n✅ Done!")
