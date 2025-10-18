#!/bin/bash

echo "🔄 Loading snippets directly via SQL..."
echo "========================================"

# Read JSON and convert to SQL inserts
python3 << 'PYTHON_SCRIPT'
import json
import hashlib

with open('python-agent-service/processed_snippets.json', 'r') as f:
    data = json.load(f)

snippets = data if isinstance(data, list) else data.get('snippets', [])

print(f"-- Loading {len(snippets)} snippets")
print("BEGIN;")

for i, snippet in enumerate(snippets[:50], 1):  # Load first 50 for now
    snippet_id = snippet.get('hash', hashlib.sha256(snippet['original_code'].encode()).hexdigest())[:16]
    
    title = snippet.get('explanation', 'SQL Snippet')[:100].replace("'", "''")
    content = snippet.get('original_code', '').replace("'", "''")
    status = snippet.get('status', 'pending')
    is_valid = snippet.get('is_valid', False)
    category = snippet.get('category', 'general')
    
    if is_valid:
        analysis_status = 'completed'
    elif status == 'partial':
        analysis_status = 'processing'
    else:
        analysis_status = 'pending'
    
    confidence = snippet.get('confidence', 0.5)
    if confidence >= 0.9:
        complexity = 'low'
    elif confidence >= 0.7:
        complexity = 'medium'
    else:
        complexity = 'high'
    
    print(f"""
INSERT INTO snippets (id, title, content, "fileName", "analysisStatus", complexity, purpose)
VALUES ('{snippet_id}', '{title}', '{content}', 'sqlSamples.sql', '{analysis_status}', '{complexity}', '{category}')
ON CONFLICT (id) DO NOTHING;
""")

print("COMMIT;")
print("SELECT COUNT(*) as total FROM snippets;")
PYTHON_SCRIPT

echo ""
echo "✅ SQL generated. Loading into database..."
python3 << 'PYTHON_SCRIPT' | docker exec -i snipperdoodle-postgres-1 psql -U snipper -d snipperdoodle
import json
import hashlib

with open('python-agent-service/processed_snippets.json', 'r') as f:
    data = json.load(f)

snippets = data if isinstance(data, list) else data.get('snippets', [])

print("BEGIN;")

for i, snippet in enumerate(snippets[:50], 1):
    snippet_id = snippet.get('hash', hashlib.sha256(snippet['original_code'].encode()).hexdigest())[:16]
    
    title = snippet.get('explanation', 'SQL Snippet')[:100].replace("'", "''")
    content = snippet.get('original_code', '').replace("'", "''")
    status = snippet.get('status', 'pending')
    is_valid = snippet.get('is_valid', False)
    category = snippet.get('category', 'general')
    
    if is_valid:
        analysis_status = 'completed'
    elif status == 'partial':
        analysis_status = 'processing'
    else:
        analysis_status = 'pending'
    
    confidence = snippet.get('confidence', 0.5)
    if confidence >= 0.9:
        complexity = 'low'
    elif confidence >= 0.7:
        complexity = 'medium'
    else:
        complexity = 'high'
    
    print(f"""INSERT INTO snippets (id, title, content, "fileName", "analysisStatus", complexity, purpose) VALUES ('{snippet_id}', '{title}', '{content}', 'sqlSamples.sql', '{analysis_status}', '{complexity}', '{category}') ON CONFLICT (id) DO NOTHING;""")

print("COMMIT;")
print("SELECT COUNT(*) as total FROM snippets;")
PYTHON_SCRIPT

echo ""
echo "✅ Done! Checking database..."
docker exec snipperdoodle-postgres-1 psql -U snipper -d snipperdoodle -c "SELECT COUNT(*) as total, \"analysisStatus\", complexity FROM snippets GROUP BY \"analysisStatus\", complexity ORDER BY COUNT(*) DESC LIMIT 10;"
