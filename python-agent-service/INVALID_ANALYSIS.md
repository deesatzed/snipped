# Invalid Snippets Analysis & Mitigation Strategy

## Problem Statement
- **35.2% of extracted snippets (63/179) are marked invalid**
- Root causes: extraction patterns, nested structures, incomplete queries
- Impact: Reduced usability, poor data quality, user frustration

---

## Root Cause Analysis (5-7 Sources)

### 1. **Incomplete Query Extraction** (Estimated 40% of invalids)
**Problem**: Regex patterns cut off mid-query, leaving unbalanced parentheses/brackets
```sql
-- Extracted as:
SELECT (SELECT TOP 1 NAME FROM CLARITY_EMP ce WHERE ce.USER_ID = (SELECT top 1 TT_USER_ID 
FROM [Clarity].[dbo].TRTTEAM_AUDIT WHERE ...
-- Missing closing parentheses and FROM clause
```
**Evidence**: Snippets #4, #10 in processed output show incomplete subqueries

### 2. **Nested Subquery Complexity** (Estimated 30% of invalids)
**Problem**: Multiple levels of nesting confuse parenthesis matching
```sql
SELECT (SELECT TOP 1 (SELECT ... FROM ...) AS nested FROM ...)
-- Parser gets lost tracking depth
```
**Evidence**: String concatenation snippets with STUFF/FOR XML PATH

### 3. **CTE Boundary Detection Failure** (Estimated 15% of invalids)
**Problem**: CTEs span multiple statements; extraction cuts at wrong boundary
```sql
WITH cte1 AS (...), cte2 AS (...), cte3 AS (...)
SELECT ...  -- Extraction might stop at first comma
```

### 4. **Temporary Table References** (Estimated 10% of invalids)
**Problem**: `#temp_table` references without CREATE/DROP context
```sql
SELECT FROM #readm  -- No context about what #readm is
```

### 5. **Variable Declarations** (Estimated 3% of invalids)
**Problem**: `@variable` declarations split from usage
```sql
DECLARE @startdt AS DATETIME = '8/16/2016';
-- Later: WHERE date BETWEEN @startdt AND @enddt
-- These get extracted separately, making second one invalid
```

### 6. **Comment Contamination** (Estimated 2% of invalids)
**Problem**: Commented-out SQL mixed with active code
```sql
--SELECT * FROM old_table
SELECT * FROM new_table  -- Extraction includes both
```

---

## Mitigation Strategy (3 Options → Best Hybrid)

### **Option 1: Aggressive Validation + Repair**
- Attempt to fix unbalanced parentheses automatically
- Add missing closing brackets
- **Pros**: Recovers many snippets
- **Cons**: May create false positives, slow processing

### **Option 2: Smarter Extraction Patterns**
- Use AST-based parsing instead of regex
- Implement proper SQL tokenizer
- **Pros**: More accurate extraction
- **Cons**: Complex to implement, slower

### **Option 3: Hybrid Approach (RECOMMENDED)** ⭐
- **Tier 1**: Improve regex patterns (quick wins)
- **Tier 2**: Add repair logic for common issues
- **Tier 3**: Mark unfixable as "partial" instead of "invalid"
- **Tier 4**: Implement optional AST parsing for high-value snippets

---

## Implementation Plan

### **Phase 1: Quick Wins (30 minutes)**

#### 1.1 Improve Parenthesis Matching
```python
def balance_parentheses(code: str) -> tuple[str, bool]:
    """
    Attempt to balance parentheses and brackets.
    Returns (fixed_code, was_fixed)
    """
    open_parens = code.count('(') - code.count(')')
    open_brackets = code.count('[') - code.count(']')
    
    if open_parens > 0:
        code += ')' * open_parens
    if open_brackets > 0:
        code += ']' * open_brackets
    
    return code, (open_parens > 0 or open_brackets > 0)
```

#### 1.2 Improve CTE Extraction
```python
# Current: Stops at first comma
# New: Detect CTE pattern and extract full WITH clause

CTE_PATTERN = r'WITH\s+(\w+\s+AS\s*\([^)]+\)(?:\s*,\s*\w+\s+AS\s*\([^)]+\))*)'
# Use recursive matching for nested parentheses
```

#### 1.3 Improve Subquery Detection
```python
# Detect incomplete subqueries
INCOMPLETE_SUBQUERY = r'SELECT\s+\([^)]*$'  # Unclosed paren at end

# If detected, try to find matching closing paren in next snippet
```

### **Phase 2: Repair Logic (1 hour)**

#### 2.1 Auto-Repair Common Patterns
```python
def repair_snippet(code: str) -> tuple[str, str]:
    """
    Attempt to repair common SQL issues.
    Returns (repaired_code, repair_type)
    """
    repairs = []
    
    # Repair 1: Add missing FROM clause
    if 'SELECT' in code and 'FROM' not in code and '(' not in code:
        # Likely a SELECT without FROM (valid in some cases)
        repairs.append('added_implicit_from')
    
    # Repair 2: Balance parentheses
    code, was_balanced = balance_parentheses(code)
    if was_balanced:
        repairs.append('balanced_parens')
    
    # Repair 3: Remove trailing commas
    code = code.rstrip(',').rstrip()
    if code.endswith(','):
        repairs.append('removed_trailing_comma')
    
    # Repair 4: Add missing semicolon
    if not code.rstrip().endswith(';'):
        code += ';'
        repairs.append('added_semicolon')
    
    return code, '|'.join(repairs) if repairs else 'none'
```

#### 2.2 Add "Partial" Status
```python
# Instead of just valid/invalid, use:
# - valid: Passes all checks
# - partial: Repaired but may be incomplete
# - invalid: Cannot be repaired
```

### **Phase 3: Enhanced Validation (30 minutes)**

#### 3.1 Context-Aware Validation
```python
def validate_with_context(code: str, context: dict) -> dict:
    """
    Validate considering:
    - Declared variables (@vars)
    - Temporary tables (#tables)
    - CTEs (WITH clauses)
    """
    validation = {
        'is_valid': True,
        'issues': [],
        'repairs_applied': [],
        'confidence': 1.0
    }
    
    # Check for undeclared variables
    variables_used = re.findall(r'@\w+', code)
    if variables_used and '@' not in context.get('declarations', ''):
        validation['issues'].append('undeclared_variables')
        validation['confidence'] -= 0.1
    
    # Check for temp table references
    temp_tables = re.findall(r'#\w+', code)
    if temp_tables and '#' not in context.get('declarations', ''):
        validation['issues'].append('undeclared_temp_tables')
        validation['confidence'] -= 0.05  # Less severe
    
    return validation
```

### **Phase 4: Optional AST Parsing (2 hours)**

For high-value snippets (CTEs, stored procedures):
```python
# Use sqlparse library for proper SQL parsing
import sqlparse

def parse_with_ast(code: str) -> dict:
    """
    Use AST-based parsing for complex queries.
    """
    try:
        parsed = sqlparse.parse(code)
        return {
            'parsed': True,
            'statements': len(parsed),
            'type': identify_statement_type(parsed[0])
        }
    except:
        return {'parsed': False}
```

---

## Expected Improvements

### **Current State**
- Valid: 116 (64.8%)
- Invalid: 63 (35.2%)

### **After Phase 1 (Quick Wins)**
- Valid: 130-140 (72-78%)
- Partial: 20-30 (11-17%)
- Invalid: 10-20 (6-11%)
- **Recovery**: 14-24 snippets (+8-13%)**

### **After Phase 2 (Repair Logic)**
- Valid: 145-155 (81-86%)
- Partial: 15-20 (8-11%)
- Invalid: 5-10 (3-6%)
- **Recovery**: 29-39 snippets (+16-22%)**

### **After Phase 3 (Context-Aware)**
- Valid: 155-165 (86-92%)
- Partial: 10-15 (6-8%)
- Invalid: 2-5 (1-3%)
- **Recovery**: 39-49 snippets (+22-27%)**

### **After Phase 4 (AST Parsing)**
- Valid: 160-170 (89-95%)
- Partial: 5-10 (3-6%)
- Invalid: 1-3 (1-2%)
- **Recovery**: 44-54 snippets (+25-30%)**

---

## Implementation Priority

### **P0 - Must Do (Phase 1)**
1. ✅ Balance parentheses/brackets
2. ✅ Improve CTE extraction regex
3. ✅ Detect incomplete subqueries

### **P1 - Should Do (Phase 2)**
4. ✅ Add repair logic
5. ✅ Implement "partial" status
6. ✅ Context-aware validation

### **P2 - Nice to Have (Phase 3-4)**
7. ⏳ AST-based parsing
8. ⏳ Multi-snippet context tracking
9. ⏳ Machine learning classification

---

## Code Changes Required

### **File: `snippet_tools.py`**
- Enhance `SQLSnippetExtractor` class
- Add `repair_snippet()` function
- Improve regex patterns
- Add `balance_parentheses()` utility

### **File: `snippet_agents.py`**
- Update `SnippetEvaluationAgent.evaluate()`
- Add repair attempt before validation
- Track repair metadata
- Return confidence scores

### **File: `main.py`**
- Add `repair_status` to `SnippetResponse` model
- Add `confidence_score` field
- Add `/repair-snippets` endpoint for batch repair

### **New File: `snippet_repair.py`**
- Dedicated repair logic module
- Reusable repair functions
- Repair history tracking

---

## Testing Strategy

### **Unit Tests**
```python
def test_balance_parentheses():
    assert balance_parentheses("SELECT (")[0] == "SELECT ()"
    assert balance_parentheses("SELECT [")[0] == "SELECT []"

def test_repair_snippet():
    code = "SELECT col1, col2,"  # Trailing comma
    repaired, repairs = repair_snippet(code)
    assert "removed_trailing_comma" in repairs

def test_context_aware_validation():
    code = "SELECT @var FROM table"
    context = {'declarations': '@var = 5'}
    result = validate_with_context(code, context)
    assert result['confidence'] == 1.0
```

### **Integration Tests**
```python
def test_pipeline_with_repairs():
    # Process sqlSamples.sql with repair enabled
    results = orchestrator.process_file(path, enable_repairs=True)
    
    # Verify improvement
    valid_count = sum(1 for s in results if s.is_valid)
    assert valid_count > 116  # Should improve from baseline
```

---

## Rollout Plan

### **Week 1**
- Implement Phase 1 (Quick Wins)
- Run tests on sqlSamples.sql
- Verify 8-13% improvement
- Deploy to staging

### **Week 2**
- Implement Phase 2 (Repair Logic)
- Add "partial" status tracking
- Run full test suite
- Verify 16-22% improvement

### **Week 3**
- Implement Phase 3 (Context-Aware)
- Add confidence scoring
- Performance testing
- Verify 22-27% improvement

### **Week 4**
- Optional: Phase 4 (AST Parsing)
- Production deployment
- Monitor error rates
- Gather user feedback

---

## Success Metrics

| Metric | Current | Target | Timeline |
|--------|---------|--------|----------|
| Valid % | 64.8% | 85%+ | Week 2 |
| Invalid % | 35.2% | <10% | Week 3 |
| Processing Speed | 100/sec | 80/sec | Week 2 |
| User Satisfaction | N/A | 4.5/5 | Week 4 |
| False Positives | N/A | <2% | Week 3 |

---

## Risk Mitigation

### **Risk 1: Over-Repair Creates False Positives**
- **Mitigation**: Strict validation after repair, confidence scoring
- **Fallback**: Keep original code, mark as "repaired_with_risk"

### **Risk 2: Performance Degradation**
- **Mitigation**: Phase repairs, cache results, async processing
- **Fallback**: Disable repairs for large files

### **Risk 3: Breaking Changes**
- **Mitigation**: Feature flag, gradual rollout, A/B testing
- **Fallback**: Revert to original validation logic

---

## Recommended Next Steps

1. **Start with Phase 1** (30 min) - Quick wins, low risk
2. **Test on sqlSamples.sql** - Verify 8-13% improvement
3. **Proceed to Phase 2** (1 hour) - Repair logic
4. **Measure impact** - Track metrics
5. **Iterate** - Gather feedback, refine patterns

**Estimated Total Time**: 4-6 hours for full implementation
**Expected ROI**: 25-30% improvement in valid snippets
