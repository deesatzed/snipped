# How to Add Files for Parsing

## 📁 Quick Overview

There are **3 ways** to add SQL files for the Agent Service to parse:

1. **Upload via Web UI** (Easiest)
2. **Copy to uploads/ folder** (Quick)
3. **Process via CLI** (Advanced)

---

## 🌐 Method 1: Upload via Web UI (Recommended)

### Step 1: Open Snipperdoodle
```
http://localhost:3000
```

### Step 2: Navigate to Upload
- Click **"Upload Document"** button
- Or go to **Settings → Upload**

### Step 3: Select File
- Choose your SQL file (`.sql`, `.py`, `.js`)
- Max size: 100MB

### Step 4: Confirm Upload
- Click **"Upload"**
- Wait for processing (usually 2-5 seconds)
- View results in **Snippets** tab

### Step 5: View Snippets
- Go to **Snippets** tab
- Filter by category
- Search by tag
- View details

---

## 📂 Method 2: Copy to uploads/ Folder (Quick)

### Step 1: Prepare Your File
```bash
# Your SQL file
/path/to/your/file.sql
```

### Step 2: Copy to uploads/
```bash
# Option A: Copy to project uploads folder
cp /path/to/your/file.sql /Volumes/WS4TB/snipperdoodle/uploads/

# Option B: Copy to Docker volume
docker cp /path/to/your/file.sql snipperdoodle_agent-service_1:/app/uploads/
```

### Step 3: Process File
```bash
# From host machine
docker-compose exec agent-service python3 -c "
from snippet_agents import SnippetProcessingOrchestrator
orchestrator = SnippetProcessingOrchestrator()
results = orchestrator.process_file('/app/uploads/your_file.sql')
print(f'Processed {len(results)} snippets')
"
```

### Step 4: Load to Database
```bash
docker-compose exec agent-service python3 load_to_snipperdoodle.py
```

### Step 5: View in UI
```
http://localhost:3000/snippets
```

---

## 🖥️ Method 3: Process via CLI (Advanced)

### Step 1: Copy File to uploads/
```bash
cp /path/to/your/file.sql /Volumes/WS4TB/snipperdoodle/uploads/
```

### Step 2: Process Using Python Script
```bash
cd /Volumes/WS4TB/snipperdoodle/python-agent-service

# Activate virtual environment
source .venv/bin/activate

# Process file
python3 -c "
from snippet_agents import SnippetProcessingOrchestrator
import json

orchestrator = SnippetProcessingOrchestrator()
results = orchestrator.process_file('../uploads/your_file.sql')

# Export results
with open('results.json', 'w') as f:
    json.dump([r.__dict__ for r in results], f, indent=2)

print(f'✅ Processed {len(results)} snippets')
print(f'📊 Valid: {sum(1 for r in results if r.is_valid)}')
print(f'❌ Invalid: {sum(1 for r in results if not r.is_valid)}')
"
```

### Step 3: Load Results
```bash
python3 load_to_snipperdoodle.py --file results.json
```

---

## 📋 File Requirements

### Supported Formats
- ✅ `.sql` - SQL files (T-SQL, PostgreSQL, MySQL)
- ✅ `.py` - Python files
- ✅ `.js` - JavaScript files
- ✅ `.ts` - TypeScript files
- ✅ `.txt` - Text files with code

### File Size Limits
- **Small**: <1MB (instant)
- **Medium**: 1-10MB (<1 second)
- **Large**: 10-100MB (1-10 seconds)
- **Very Large**: 100MB+ (batch processing)

### File Content
- Should contain code snippets
- Can be mixed with comments
- Can have multiple statements
- Supports nested structures

---

## 🔄 Batch Processing Multiple Files

### Step 1: Prepare Files
```bash
# Create a directory with SQL files
mkdir /Volumes/WS4TB/snipperdoodle/uploads/batch
cp file1.sql file2.sql file3.sql /Volumes/WS4TB/snipperdoodle/uploads/batch/
```

### Step 2: Create Batch Script
```bash
cat > /Volumes/WS4TB/snipperdoodle/python-agent-service/batch_process.py << 'EOF'
#!/usr/bin/env python3
import os
import json
from snippet_agents import SnippetProcessingOrchestrator

orchestrator = SnippetProcessingOrchestrator()
batch_dir = "/app/uploads/batch"
all_results = []

print(f"\n{'='*80}")
print("BATCH PROCESSING")
print(f"{'='*80}\n")

for filename in os.listdir(batch_dir):
    if filename.endswith(".sql"):
        filepath = os.path.join(batch_dir, filename)
        print(f"Processing: {filename}")
        
        results = orchestrator.process_file(filepath)
        all_results.extend(results)
        
        print(f"  ✅ {len(results)} snippets extracted\n")

print(f"{'='*80}")
print(f"TOTAL: {len(all_results)} snippets from {len(os.listdir(batch_dir))} files")
print(f"{'='*80}\n")

# Export combined results
with open("/app/batch_results.json", "w") as f:
    json.dump([r.__dict__ for r in all_results], f, indent=2)

print("✅ Results saved to batch_results.json")
EOF

chmod +x /Volumes/WS4TB/snipperdoodle/python-agent-service/batch_process.py
```

### Step 3: Run Batch Processing
```bash
docker-compose exec agent-service python3 batch_process.py
```

### Step 4: Load All Results
```bash
docker-compose exec agent-service python3 load_to_snipperdoodle.py \
  --file batch_results.json
```

---

## ✅ Verify File Was Processed

### Check in Web UI
1. Open http://localhost:3000
2. Go to **Snippets** tab
3. Look for your file in **Source File** column
4. Filter by category or search by tag

### Check via API
```bash
# Get all snippets
curl http://localhost:3000/api/snippets

# Filter by source file
curl "http://localhost:3000/api/snippets?source=your_file.sql"

# Get statistics
curl http://localhost:3000/api/snippets/stats
```

### Check in Database
```bash
# Connect to database
docker-compose exec postgres psql -U snipper -d snipperdoodle

# View snippets from your file
SELECT COUNT(*), source_file FROM snippets GROUP BY source_file;

# View specific file
SELECT code, category, is_valid FROM snippets WHERE source_file LIKE '%your_file%';

# Exit
\q
```

---

## 🐛 Troubleshooting File Upload

### Issue: "File not found"
```bash
# Check file exists
ls -la /Volumes/WS4TB/snipperdoodle/uploads/

# Check file permissions
chmod 644 /Volumes/WS4TB/snipperdoodle/uploads/your_file.sql
```

### Issue: "File too large"
```bash
# Check file size
du -h /path/to/your/file.sql

# Split large file
split -l 10000 large_file.sql split_

# Process each part
for file in split_*; do
  docker-compose exec agent-service python3 process_samples.py "$file"
done
```

### Issue: "Processing failed"
```bash
# Check logs
docker-compose logs agent-service

# Verify file format
file /Volumes/WS4TB/snipperdoodle/uploads/your_file.sql

# Test with sample file
docker-compose exec agent-service python3 process_samples.py
```

### Issue: "Snippets not appearing"
```bash
# Check if loaded
curl http://localhost:3000/api/snippets | jq '.[] | select(.source_file | contains("your_file"))'

# Check database
docker-compose exec postgres psql -U snipper -d snipperdoodle -c \
  "SELECT COUNT(*) FROM snippets WHERE source_file LIKE '%your_file%';"

# Check logs
docker-compose logs app
```

---

## 📊 Example: Processing sqlSamples.sql

### Already Included
The project includes a sample file: `sqlSamples.sql`

### Process It
```bash
# Option 1: Via Docker
docker-compose exec agent-service python3 process_samples.py

# Option 2: Via CLI
cd python-agent-service
source .venv/bin/activate
python3 process_samples.py
```

### View Results
```
http://localhost:3000/snippets
```

### Expected Results
- **179 snippets** extracted
- **151 valid** (84.4%)
- **7 partial** (3.9%)
- **28 invalid** (15.6%)

---

## 🎯 Quick Commands Reference

### Add File
```bash
cp /path/to/file.sql /Volumes/WS4TB/snipperdoodle/uploads/
```

### Process File
```bash
docker-compose exec agent-service python3 process_samples.py
```

### Load to Database
```bash
docker-compose exec agent-service python3 load_to_snipperdoodle.py
```

### View in UI
```
http://localhost:3000/snippets
```

### Check Status
```bash
curl http://localhost:3000/api/snippets
```

---

## 📝 File Upload Workflow

```
1. Add File
   ↓
   /uploads/ folder
   ↓
2. Process
   ↓
   Extract snippets
   Validate syntax
   Categorize
   Repair issues
   ↓
3. Load
   ↓
   POST to API
   Store in database
   ↓
4. View
   ↓
   http://localhost:3000/snippets
```

---

## 🚀 Next Steps

1. ✅ Add your SQL file to `/uploads/`
2. ✅ Run `docker-compose exec agent-service python3 process_samples.py`
3. ✅ Run `docker-compose exec agent-service python3 load_to_snipperdoodle.py`
4. ✅ View results at http://localhost:3000/snippets

---

**Last Updated**: 2025-10-15  
**Status**: Ready to Use  
**Support**: See DOCUMENTATION_INDEX.md
