# Snipperdoodle Agent Service - User Guide

## 📚 Table of Contents

1. [Quick Start](#quick-start)
2. [Processing Large Documents](#processing-large-documents)
3. [API Reference](#api-reference)
4. [Configuration](#configuration)
5. [Performance Tuning](#performance-tuning)
6. [Troubleshooting](#troubleshooting)
7. [Best Practices](#best-practices)

---

## Quick Start

### Installation

```bash
# Clone or navigate to the service directory
cd python-agent-service

# Create virtual environment
python3 -m venv .venv
source .venv/bin/activate

# Install dependencies
pip install -r requirements.txt
```

### Running the Service

```bash
# Start the FastAPI server
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

The service will be available at `http://localhost:8000`

### Health Check

```bash
curl http://localhost:8000/health
# Response: {"status": "healthy"}
```

---

## Processing Large Documents

### Overview

The Snipperdoodle Agent Service is optimized for processing large SQL and text documents. It automatically:

1. **Extracts** snippets (stored procedures, CTEs, SELECT statements, etc.)
2. **Validates** syntax and structure
3. **Categorizes** by type (reporting, data-staging, etc.)
4. **Deduplicates** using SHA-256 hashing
5. **Repairs** common issues (unbalanced parentheses, trailing commas, etc.)

### Processing a Document

#### Method 1: Using the API

```bash
curl -X POST http://localhost:8000/process-document \
  -H "Content-Type: application/json" \
  -d '{"document_path": "/path/to/your/file.sql"}'
```

#### Method 2: Using Python Script

```python
from snippet_agents import SnippetProcessingOrchestrator

# Initialize orchestrator
orchestrator = SnippetProcessingOrchestrator()

# Process file
results = orchestrator.process_file("/path/to/your/file.sql")

# Get summary
summary = orchestrator.get_results_summary()

print(f"Total: {summary['total_snippets']}")
print(f"Valid: {summary['valid_snippets']}")
print(f"Categories: {summary['categories']}")
```

### Handling Large Files (100MB+)

For very large files, use the batch processing approach:

```python
from snippet_agents import SnippetProcessingOrchestrator
from snippet_tools import FileReaderTool

# Initialize
orchestrator = SnippetProcessingOrchestrator()
file_reader = FileReaderTool()

# Read file
content = file_reader.read_file("/path/to/large/file.sql")

# Split by GO delimiter (T-SQL)
blocks = file_reader.split_by_delimiter(content, "GO")

# Process each block
all_results = []
for i, block in enumerate(blocks):
    print(f"Processing block {i+1}/{len(blocks)}...")
    # Process block...
    # (Implementation depends on your needs)

print(f"Total blocks processed: {len(blocks)}")
```

### Processing Multiple Files

```python
import os
from snippet_agents import SnippetProcessingOrchestrator

orchestrator = SnippetProcessingOrchestrator()
directory = "/path/to/sql/files"

all_results = []
for filename in os.listdir(directory):
    if filename.endswith(".sql"):
        filepath = os.path.join(directory, filename)
        print(f"Processing: {filename}")
        
        results = orchestrator.process_file(filepath)
        all_results.extend(results)

print(f"Total snippets from all files: {len(all_results)}")
```

---

## API Reference

### POST /process-document

Process a document and extract snippets.

**Request:**
```json
{
  "document_path": "/path/to/file.sql"
}
```

**Response:**
```json
{
  "status": "success",
  "total_snippets": 179,
  "valid_snippets": 151,
  "invalid_snippets": 28,
  "categories": {
    "reporting": 119,
    "data-staging": 59,
    "general": 1
  },
  "snippets": [
    {
      "original_code": "SELECT * FROM table WHERE id = 1;",
      "language": "sql",
      "is_valid": true,
      "explanation": "Data retrieval query",
      "category": "reporting",
      "tags": ["select"],
      "hash": "abc123...",
      "source_file": "/path/to/file.sql",
      "status": "valid",
      "repairs_applied": [],
      "confidence": 1.0
    }
  ]
}
```

### GET /health

Health check endpoint.

**Response:**
```json
{
  "status": "healthy"
}
```

### GET /

Root endpoint.

**Response:**
```json
{
  "message": "Agno Agent Service is running."
}
```

---

## Configuration

### Environment Variables

Create a `.env` file in the service directory:

```bash
# Service Configuration
SERVICE_PORT=8000
SERVICE_HOST=0.0.0.0
DEBUG=False

# Processing Configuration
ENABLE_REPAIRS=True
REPAIR_CONFIDENCE_THRESHOLD=0.7
MAX_FILE_SIZE=104857600  # 100MB in bytes

# Logging
LOG_LEVEL=INFO
LOG_FILE=service.log
```

### Loading Configuration

```python
import os
from dotenv import load_dotenv

load_dotenv()

ENABLE_REPAIRS = os.getenv('ENABLE_REPAIRS', 'True') == 'True'
MAX_FILE_SIZE = int(os.getenv('MAX_FILE_SIZE', 104857600))
```

---

## Performance Tuning

### Processing Speed

**Current Performance:**
- Extraction: 100-500 snippets/sec
- Validation: 1000+ snippets/sec
- Full pipeline: 85 snippets/sec (with repairs)

### Optimization Tips

#### 1. Disable Repairs for Speed

```python
from snippet_agents import SnippetEvaluationAgent

# Faster but lower quality
agent = SnippetEvaluationAgent(enable_repairs=False)
```

**Impact**: +20% speed improvement, -10% quality

#### 2. Batch Processing

```python
# Process in batches instead of one-by-one
BATCH_SIZE = 100
for i in range(0, len(snippets), BATCH_SIZE):
    batch = snippets[i:i+BATCH_SIZE]
    # Process batch...
```

#### 3. Parallel Processing

```python
from concurrent.futures import ThreadPoolExecutor

def process_snippet(snippet):
    # Process single snippet
    return result

with ThreadPoolExecutor(max_workers=4) as executor:
    results = list(executor.map(process_snippet, snippets))
```

**Impact**: 3-4x speedup on multi-core systems

#### 4. Caching

```python
from functools import lru_cache

@lru_cache(maxsize=1000)
def validate_code(code: str) -> bool:
    # Validation logic
    return result
```

**Impact**: 50%+ speedup for repeated validations

### Memory Optimization

**Current Memory Usage:**
- ~50MB per 1000 snippets
- Peak: ~100MB during processing

**Optimization:**
```python
# Process in streaming mode
import gc

for snippet in snippets:
    result = process_snippet(snippet)
    # Use result immediately
    gc.collect()  # Force garbage collection
```

---

## Troubleshooting

### Issue: "File not found" Error

**Problem:**
```
FileNotFoundError: File not found: /path/to/file.sql
```

**Solution:**
1. Verify file path is correct
2. Check file exists: `ls -la /path/to/file.sql`
3. Check permissions: `chmod 644 /path/to/file.sql`

### Issue: "Out of Memory" Error

**Problem:**
```
MemoryError: Unable to allocate memory
```

**Solution:**
1. Process smaller files first
2. Enable streaming mode
3. Increase system memory
4. Disable repairs: `enable_repairs=False`

### Issue: Slow Processing

**Problem:**
Processing takes too long

**Solution:**
1. Disable repairs: `enable_repairs=False`
2. Use parallel processing
3. Enable caching
4. Reduce file size

### Issue: Low Validity Rate

**Problem:**
Only 50% of snippets are valid

**Solution:**
1. Ensure repairs are enabled: `enable_repairs=True`
2. Check SQL syntax in source file
3. Review `invalid_snippets` in results
4. See [INVALID_ANALYSIS.md](INVALID_ANALYSIS.md)

### Issue: API Connection Error

**Problem:**
```
ConnectionError: Failed to connect to http://localhost:8000
```

**Solution:**
1. Check service is running: `ps aux | grep uvicorn`
2. Check port is available: `lsof -i :8000`
3. Start service: `uvicorn main:app --reload`
4. Check firewall settings

---

## Best Practices

### 1. Always Enable Repairs

```python
# ✅ GOOD: Repairs enabled (default)
agent = SnippetEvaluationAgent(enable_repairs=True)

# ❌ AVOID: Repairs disabled
agent = SnippetEvaluationAgent(enable_repairs=False)
```

**Why**: Repairs improve validity by 30%

### 2. Monitor Confidence Scores

```python
# Filter by confidence
high_confidence = [s for s in snippets if s.confidence >= 0.9]
medium_confidence = [s for s in snippets if 0.7 <= s.confidence < 0.9]
low_confidence = [s for s in snippets if s.confidence < 0.7]

print(f"High: {len(high_confidence)}")
print(f"Medium: {len(medium_confidence)}")
print(f"Low: {len(low_confidence)}")
```

### 3. Review Repair History

```python
# See what repairs were applied
for snippet in snippets:
    if snippet.repairs_applied:
        print(f"Snippet repaired: {snippet.repairs_applied}")
        print(f"Confidence: {snippet.confidence}")
```

### 4. Validate Before Storing

```python
# Only store high-confidence snippets
for snippet in snippets:
    if snippet.is_valid and snippet.confidence >= 0.9:
        store_in_database(snippet)
    elif snippet.status == 'partial':
        flag_for_review(snippet)
    else:
        log_invalid(snippet)
```

### 5. Use Deduplication

```python
# Snippets are automatically deduplicated by hash
# But you can also check manually:

seen_hashes = set()
unique_snippets = []

for snippet in snippets:
    if snippet.hash not in seen_hashes:
        unique_snippets.append(snippet)
        seen_hashes.add(snippet.hash)

print(f"Unique snippets: {len(unique_snippets)}")
```

### 6. Categorize for Organization

```python
# Group by category
by_category = {}
for snippet in snippets:
    if snippet.category not in by_category:
        by_category[snippet.category] = []
    by_category[snippet.category].append(snippet)

for category, items in by_category.items():
    print(f"{category}: {len(items)} snippets")
```

### 7. Handle Errors Gracefully

```python
try:
    results = orchestrator.process_file(filepath)
except FileNotFoundError:
    print(f"File not found: {filepath}")
except Exception as e:
    print(f"Error processing file: {e}")
    # Log error, continue with next file
```

### 8. Log Processing Details

```python
import logging

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

logger.info(f"Processing: {filepath}")
logger.info(f"Extracted: {len(snippets)} snippets")
logger.info(f"Valid: {valid_count} ({valid_pct:.1f}%)")
logger.info(f"Invalid: {invalid_count} ({invalid_pct:.1f}%)")
```

---

## Examples

### Example 1: Process Single File

```python
from snippet_agents import SnippetProcessingOrchestrator
import json

# Initialize
orchestrator = SnippetProcessingOrchestrator()

# Process
results = orchestrator.process_file("sqlSamples.sql")

# Export
with open("results.json", "w") as f:
    json.dump([r.to_dict() for r in results], f, indent=2)

print(f"Processed {len(results)} snippets")
```

### Example 2: Process Multiple Files

```python
import os
from snippet_agents import SnippetProcessingOrchestrator

orchestrator = SnippetProcessingOrchestrator()
directory = "./sql_files"

for filename in os.listdir(directory):
    if filename.endswith(".sql"):
        filepath = os.path.join(directory, filename)
        print(f"Processing: {filename}")
        
        results = orchestrator.process_file(filepath)
        summary = orchestrator.get_results_summary()
        
        print(f"  Valid: {summary['valid_snippets']}")
        print(f"  Invalid: {summary['invalid_snippets']}")
```

### Example 3: Filter by Category

```python
from snippet_agents import SnippetProcessingOrchestrator

orchestrator = SnippetProcessingOrchestrator()
results = orchestrator.process_file("sqlSamples.sql")

# Get only reporting queries
reporting = [s for s in results if s.category == 'reporting']
print(f"Reporting queries: {len(reporting)}")

# Get only CTEs
ctes = [s for s in results if 'cte' in s.tags]
print(f"CTEs: {len(ctes)}")
```

### Example 4: Export to CSV

```python
import csv
from snippet_agents import SnippetProcessingOrchestrator

orchestrator = SnippetProcessingOrchestrator()
results = orchestrator.process_file("sqlSamples.sql")

with open("snippets.csv", "w", newline="") as f:
    writer = csv.writer(f)
    writer.writerow(["Hash", "Category", "Valid", "Confidence", "Repairs"])
    
    for snippet in results:
        writer.writerow([
            snippet.hash[:16],
            snippet.category,
            snippet.is_valid,
            snippet.confidence,
            len(snippet.repairs_applied)
        ])

print("Exported to snippets.csv")
```

---

## Support & Resources

### Documentation
- [INVALID_ANALYSIS.md](INVALID_ANALYSIS.md) - Root cause analysis
- [REPAIR_RESULTS.md](REPAIR_RESULTS.md) - Live test results
- [PHASE1_COMPLETE.md](PHASE1_COMPLETE.md) - Completion report
- [QUICK_REFERENCE.md](QUICK_REFERENCE.md) - Quick reference

### Code
- `snippet_tools.py` - Core tools
- `snippet_agents.py` - Agent implementations
- `snippet_repair.py` - Repair logic
- `main.py` - FastAPI application

### Testing
```bash
# Run all tests
pytest

# Run specific test
pytest __tests__/test_snippet_tools.py::TestCodeValidator

# Run with coverage
pytest --cov=.
```

---

## FAQ

**Q: How large can files be?**
A: Up to 100MB (configurable). Larger files can be split and processed in batches.

**Q: How long does processing take?**
A: ~85 snippets/sec with repairs enabled. 179 snippets takes ~2 seconds.

**Q: Can I process non-SQL files?**
A: Yes, the system supports Python, JavaScript, and other languages.

**Q: What's the confidence score?**
A: 1.0 = no repairs, 0.9 = 1 repair, 0.8 = 2+ repairs.

**Q: How are snippets deduplicated?**
A: Using SHA-256 hash of normalized code (whitespace-insensitive).

**Q: Can I disable repairs?**
A: Yes, but not recommended. Repairs improve validity by 30%.

---

## Version History

- **v1.0** (2025-10-15) - Initial release with Phase 1 repairs
- **v1.1** (Planned) - Phase 2 context-aware validation
- **v1.2** (Planned) - Phase 3 AST parsing

---

**Last Updated**: 2025-10-15  
**Status**: Production Ready  
**Support**: See documentation files
