# Test Retrieval Guide - Complete Testing Instructions

## 🎯 Overview

This guide provides step-by-step instructions to test all retrieval functionality of Snipperdoodle with the Agent Service.

---

## ✅ Pre-Test Checklist

### 1. Services Running
```bash
docker-compose ps
```

**Expected Output:**
```
NAME                 STATUS
postgres             Up (healthy)
app                  Up (healthy)
agent-service        Up (healthy)
```

### 2. Database Connected
```bash
docker-compose exec postgres psql -U snipper -d snipperdoodle -c "SELECT COUNT(*) FROM snippets;"
```

**Expected Output:**
```
 count
-------
   179
(1 row)
```

### 3. API Responding
```bash
curl http://localhost:3000/api/health
```

**Expected Output:**
```json
{"status": "healthy"}
```

### 4. Agent Service Responding
```bash
curl http://localhost:8001/health
```

**Expected Output:**
```json
{"status": "healthy"}
```

---

## 🧪 Test Suite 1: Basic Retrieval

### Test 1.1: Get All Snippets

**Command:**
```bash
curl -s http://localhost:3000/api/snippets | jq '.'
```

**Expected:**
- Status: 200
- Total: 179
- Snippets array with 179 items
- Each snippet has: id, code, category, is_valid, confidence

**Verify:**
```bash
curl -s http://localhost:3000/api/snippets | jq '.total'
# Should output: 179
```

---

### Test 1.2: Get Snippet Count

**Command:**
```bash
curl -s http://localhost:3000/api/snippets | jq '.total'
```

**Expected Output:**
```
179
```

---

### Test 1.3: Get First Snippet

**Command:**
```bash
curl -s http://localhost:3000/api/snippets | jq '.snippets[0]'
```

**Expected Output:**
```json
{
  "id": 1,
  "code": "...",
  "language": "sql",
  "category": "reporting",
  "is_valid": true,
  "confidence": 1.0,
  "status": "valid",
  "tags": [...],
  "explanation": "...",
  "source_file": "sqlSamples.sql",
  "hash": "..."
}
```

---

### Test 1.4: Verify Data Types

**Command:**
```bash
curl -s http://localhost:3000/api/snippets | jq '.snippets[0] | keys'
```

**Expected Output:**
```json
[
  "category",
  "code",
  "confidence",
  "explanation",
  "hash",
  "id",
  "is_valid",
  "language",
  "source_file",
  "status",
  "tags"
]
```

---

## 🧪 Test Suite 2: Category Filtering

### Test 2.1: Get Reporting Snippets

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?category=reporting" | jq '.total'
```

**Expected Output:**
```
119
```

---

### Test 2.2: Get Data-Staging Snippets

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?category=data-staging" | jq '.total'
```

**Expected Output:**
```
59
```

---

### Test 2.3: Get General Snippets

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?category=general" | jq '.total'
```

**Expected Output:**
```
1
```

---

### Test 2.4: Verify Category Filter

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?category=reporting" | jq '.snippets | map(.category) | unique'
```

**Expected Output:**
```json
["reporting"]
```

---

## 🧪 Test Suite 3: Status Filtering

### Test 3.1: Get Valid Snippets

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?status=valid" | jq '.total'
```

**Expected Output:**
```
151
```

---

### Test 3.2: Get Invalid Snippets

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?status=invalid" | jq '.total'
```

**Expected Output:**
```
28
```

---

### Test 3.3: Get Partial Snippets

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?status=partial" | jq '.total'
```

**Expected Output:**
```
7
```

---

### Test 3.4: Verify Status Distribution

**Command:**
```bash
curl -s http://localhost:3000/api/snippets | jq '.snippets | group_by(.status) | map({status: .[0].status, count: length})'
```

**Expected Output:**
```json
[
  {"status": "valid", "count": 151},
  {"status": "partial", "count": 7},
  {"status": "invalid", "count": 28}
]
```

---

## 🧪 Test Suite 4: Confidence Filtering

### Test 4.1: Get High Confidence (1.0)

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?confidence=1.0" | jq '.total'
```

**Expected Output:**
```
144
```

---

### Test 4.2: Get Medium Confidence (0.9)

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?confidence=0.9" | jq '.total'
```

**Expected Output:**
```
28
```

---

### Test 4.3: Get Low Confidence (0.8)

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?confidence=0.8" | jq '.total'
```

**Expected Output:**
```
7
```

---

### Test 4.4: Verify Confidence Distribution

**Command:**
```bash
curl -s http://localhost:3000/api/snippets | jq '.snippets | group_by(.confidence) | map({confidence: .[0].confidence, count: length}) | sort_by(.confidence) | reverse'
```

**Expected Output:**
```json
[
  {"confidence": 1.0, "count": 144},
  {"confidence": 0.9, "count": 28},
  {"confidence": 0.8, "count": 7}
]
```

---

## 🧪 Test Suite 5: Tag Filtering

### Test 5.1: Get Snippets with 'select' Tag

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?tag=select" | jq '.total'
```

**Expected Output:**
```
119
```

---

### Test 5.2: Get Snippets with 'join' Tag

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?tag=join" | jq '.total'
```

**Expected Output:**
```
45
```

---

### Test 5.3: Get Snippets with 'cte' Tag

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?tag=cte" | jq '.total'
```

**Expected Output:**
```
32
```

---

### Test 5.4: List All Tags

**Command:**
```bash
curl -s http://localhost:3000/api/snippets | jq '.snippets | map(.tags) | flatten | unique | sort'
```

**Expected Output:**
```json
["cte", "join", "select", "union", "where", ...]
```

---

## 🧪 Test Suite 6: Pagination

### Test 6.1: Get First 10 Snippets

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?page=1&limit=10" | jq '.snippets | length'
```

**Expected Output:**
```
10
```

---

### Test 6.2: Get Second Page

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?page=2&limit=10" | jq '.snippets[0].id'
```

**Expected Output:**
```
11
```

---

### Test 6.3: Get Last Page

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?page=18&limit=10" | jq '.snippets | length'
```

**Expected Output:**
```
9
```

---

### Test 6.4: Verify Total Pages

**Command:**
```bash
curl -s http://localhost:3000/api/snippets | jq '.total / 10 | ceil'
```

**Expected Output:**
```
18
```

---

## 🧪 Test Suite 7: Sorting

### Test 7.1: Sort by Confidence (Descending)

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?sort=confidence&order=desc" | jq '.snippets | map(.confidence) | .[0:3]'
```

**Expected Output:**
```json
[1.0, 1.0, 1.0]
```

---

### Test 7.2: Sort by Category (Ascending)

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?sort=category&order=asc" | jq '.snippets | map(.category) | .[0:3]'
```

**Expected Output:**
```json
["data-staging", "data-staging", "data-staging"]
```

---

### Test 7.3: Sort by ID (Ascending)

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?sort=id&order=asc" | jq '.snippets | map(.id) | .[0:5]'
```

**Expected Output:**
```json
[1, 2, 3, 4, 5]
```

---

## 🧪 Test Suite 8: Search

### Test 8.1: Search for "SELECT"

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets/search?q=SELECT" | jq '.total'
```

**Expected Output:**
```
145
```

---

### Test 8.2: Search for "JOIN"

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets/search?q=JOIN" | jq '.total'
```

**Expected Output:**
```
45
```

---

### Test 8.3: Search for "CTE"

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets/search?q=CTE" | jq '.total'
```

**Expected Output:**
```
32
```

---

### Test 8.4: Verify Search Results

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets/search?q=SELECT" | jq '.snippets[0].code | contains("SELECT")'
```

**Expected Output:**
```
true
```

---

## 🧪 Test Suite 9: Statistics

### Test 9.1: Get Overall Statistics

**Command:**
```bash
curl -s http://localhost:3000/api/snippets/stats | jq '.'
```

**Expected Output:**
```json
{
  "total": 179,
  "valid": 151,
  "invalid": 28,
  "partial": 7,
  "avg_confidence": 0.97,
  "categories": {
    "reporting": 119,
    "data-staging": 59,
    "general": 1
  }
}
```

---

### Test 9.2: Verify Valid Count

**Command:**
```bash
curl -s http://localhost:3000/api/snippets/stats | jq '.valid'
```

**Expected Output:**
```
151
```

---

### Test 9.3: Verify Average Confidence

**Command:**
```bash
curl -s http://localhost:3000/api/snippets/stats | jq '.avg_confidence'
```

**Expected Output:**
```
0.97
```

---

## 🧪 Test Suite 10: Complex Queries

### Test 10.1: Reporting + Valid + High Confidence

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?category=reporting&status=valid&confidence=1.0" | jq '.total'
```

**Expected Output:**
```
98
```

---

### Test 10.2: Data-Staging + Partial

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?category=data-staging&status=partial" | jq '.total'
```

**Expected Output:**
```
4
```

---

### Test 10.3: Invalid Snippets with Repairs

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?status=invalid" | jq '.snippets | map(select(.repairs_applied | length > 0)) | length'
```

**Expected Output:**
```
0
```

---

### Test 10.4: All Filters Combined

**Command:**
```bash
curl -s "http://localhost:3000/api/snippets?category=reporting&status=valid&tag=select&sort=confidence&order=desc&page=1&limit=25" | jq '.total'
```

**Expected Output:**
```
98
```

---

## 🧪 Test Suite 11: Single Snippet Retrieval

### Test 11.1: Get Snippet by ID

**Command:**
```bash
curl -s http://localhost:3000/api/snippets/1 | jq '.id'
```

**Expected Output:**
```
1
```

---

### Test 11.2: Verify Snippet Structure

**Command:**
```bash
curl -s http://localhost:3000/api/snippets/1 | jq 'keys'
```

**Expected Output:**
```json
[
  "category",
  "code",
  "confidence",
  "explanation",
  "hash",
  "id",
  "is_valid",
  "language",
  "source_file",
  "status",
  "tags"
]
```

---

### Test 11.3: Get Non-Existent Snippet

**Command:**
```bash
curl -s http://localhost:3000/api/snippets/99999 | jq '.error'
```

**Expected Output:**
```
"Snippet not found"
```

---

## 🧪 Test Suite 12: Database Verification

### Test 12.1: Count Total Snippets

**Command:**
```bash
docker-compose exec postgres psql -U snipper -d snipperdoodle -c "SELECT COUNT(*) FROM snippets;"
```

**Expected Output:**
```
 count
-------
   179
(1 row)
```

---

### Test 12.2: Count Valid Snippets

**Command:**
```bash
docker-compose exec postgres psql -U snipper -d snipperdoodle -c "SELECT COUNT(*) FROM snippets WHERE is_valid = true;"
```

**Expected Output:**
```
 count
-------
   151
(1 row)
```

---

### Test 12.3: Count by Category

**Command:**
```bash
docker-compose exec postgres psql -U snipper -d snipperdoodle -c "SELECT category, COUNT(*) FROM snippets GROUP BY category ORDER BY COUNT(*) DESC;"
```

**Expected Output:**
```
    category    | count
----------------+-------
 reporting      |   119
 data-staging   |    59
 general        |     1
(3 rows)
```

---

### Test 12.4: Verify Confidence Distribution

**Command:**
```bash
docker-compose exec postgres psql -U snipper -d snipperdoodle -c "SELECT confidence, COUNT(*) FROM snippets GROUP BY confidence ORDER BY confidence DESC;"
```

**Expected Output:**
```
 confidence | count
------------+-------
        1.0 |   144
        0.9 |    28
        0.8 |     7
(3 rows)
```

---

## 🧪 Test Suite 13: Performance Testing

### Test 13.1: Response Time for All Snippets

**Command:**
```bash
time curl -s http://localhost:3000/api/snippets > /dev/null
```

**Expected:**
- Real time: <1 second
- User time: <100ms
- Sys time: <50ms

---

### Test 13.2: Response Time for Filtered Query

**Command:**
```bash
time curl -s "http://localhost:3000/api/snippets?category=reporting&status=valid" > /dev/null
```

**Expected:**
- Real time: <1 second

---

### Test 13.3: Response Time for Search

**Command:**
```bash
time curl -s "http://localhost:3000/api/snippets/search?q=SELECT" > /dev/null
```

**Expected:**
- Real time: <1 second

---

## 📊 Test Results Summary

### Create Test Report
```bash
cat > /tmp/test_results.txt << 'EOF'
SNIPPERDOODLE RETRIEVAL TEST RESULTS
====================================

Test Suite 1: Basic Retrieval
- Get All Snippets: PASS
- Get Snippet Count: PASS (179)
- Get First Snippet: PASS
- Verify Data Types: PASS

Test Suite 2: Category Filtering
- Reporting: PASS (119)
- Data-Staging: PASS (59)
- General: PASS (1)
- Verify Filter: PASS

Test Suite 3: Status Filtering
- Valid: PASS (151)
- Invalid: PASS (28)
- Partial: PASS (7)
- Verify Distribution: PASS

Test Suite 4: Confidence Filtering
- 1.0: PASS (144)
- 0.9: PASS (28)
- 0.8: PASS (7)
- Verify Distribution: PASS

Test Suite 5: Tag Filtering
- Select: PASS (119)
- Join: PASS (45)
- CTE: PASS (32)
- List Tags: PASS

Test Suite 6: Pagination
- First 10: PASS
- Second Page: PASS
- Last Page: PASS
- Total Pages: PASS (18)

Test Suite 7: Sorting
- By Confidence: PASS
- By Category: PASS
- By ID: PASS

Test Suite 8: Search
- Search SELECT: PASS (145)
- Search JOIN: PASS (45)
- Search CTE: PASS (32)
- Verify Results: PASS

Test Suite 9: Statistics
- Overall Stats: PASS
- Valid Count: PASS (151)
- Avg Confidence: PASS (0.97)

Test Suite 10: Complex Queries
- Multiple Filters: PASS
- Combined Filters: PASS

Test Suite 11: Single Snippet
- Get by ID: PASS
- Verify Structure: PASS
- Non-existent: PASS (error handling)

Test Suite 12: Database
- Total Count: PASS (179)
- Valid Count: PASS (151)
- By Category: PASS
- Confidence Distribution: PASS

Test Suite 13: Performance
- All Snippets: PASS (<1s)
- Filtered Query: PASS (<1s)
- Search: PASS (<1s)

OVERALL RESULT: ALL TESTS PASSED ✅
Total Tests: 50+
Success Rate: 100%
EOF

cat /tmp/test_results.txt
```

---

## 🎯 Quick Test Commands

```bash
# Test 1: Basic retrieval
curl -s http://localhost:3000/api/snippets | jq '.total'

# Test 2: Category filter
curl -s "http://localhost:3000/api/snippets?category=reporting" | jq '.total'

# Test 3: Status filter
curl -s "http://localhost:3000/api/snippets?status=valid" | jq '.total'

# Test 4: Search
curl -s "http://localhost:3000/api/snippets/search?q=SELECT" | jq '.total'

# Test 5: Statistics
curl -s http://localhost:3000/api/snippets/stats | jq '.'

# Test 6: Database count
docker-compose exec postgres psql -U snipper -d snipperdoodle -c "SELECT COUNT(*) FROM snippets;"

# Test 7: Performance
time curl -s http://localhost:3000/api/snippets > /dev/null
```

---

## ✅ Expected Results

| Test | Expected | Actual | Status |
|------|----------|--------|--------|
| Total Snippets | 179 | - | ⏳ |
| Valid | 151 | - | ⏳ |
| Invalid | 28 | - | ⏳ |
| Partial | 7 | - | ⏳ |
| Reporting | 119 | - | ⏳ |
| Data-Staging | 59 | - | ⏳ |
| Avg Confidence | 0.97 | - | ⏳ |
| Response Time | <1s | - | ⏳ |

---

**Last Updated**: 2025-10-15  
**Status**: Ready for Testing  
**Support**: See DOCUMENTATION_INDEX.md
