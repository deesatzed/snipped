# Testing Guide for Snipperdoodle Agent Service

This document describes how to run the unit and integration tests for the snippet processing pipeline.

## Setup

Before running tests, ensure you have the virtual environment activated and dependencies installed:

```bash
# Activate virtual environment
source .venv/bin/activate

# Install dependencies (including test dependencies)
pip install -r requirements.txt
```

## Running Tests

### Run All Tests

```bash
pytest
```

### Run Specific Test File

```bash
# Test tools
pytest __tests__/test_snippet_tools.py -v

# Test agents
pytest __tests__/test_snippet_agents.py -v

# Test integration pipeline
pytest __tests__/test_integration_pipeline.py -v
```

### Run Specific Test Class

```bash
pytest __tests__/test_snippet_tools.py::TestFileReaderTool -v
pytest __tests__/test_snippet_agents.py::TestSnippetExtractionAgent -v
```

### Run Specific Test Function

```bash
pytest __tests__/test_snippet_tools.py::TestFileReaderTool::test_read_file_success -v
```

### Run Tests with Coverage

```bash
pip install pytest-cov
pytest --cov=. --cov-report=html
```

## Test Structure

### Unit Tests

#### `test_snippet_tools.py`
Tests for the core tools used by agents:
- **TestFileReaderTool**: File reading and parsing
- **TestSQLSnippetExtractor**: SQL snippet extraction (procedures, CTEs, SELECT statements, etc.)
- **TestCodeValidator**: SQL validation and language detection
- **TestSnippetCategorizer**: Snippet categorization and tagging
- **TestSnippetHasher**: Hash generation and deduplication

#### `test_snippet_agents.py`
Tests for individual agents:
- **TestSnippetExtractionAgent**: Extraction agent functionality
- **TestSnippetEvaluationAgent**: Evaluation and explanation generation
- **TestSnippetCategorizationAgent**: Categorization logic
- **TestSnippetDeduplicationAgent**: Deduplication and storage preparation
- **TestSnippetProcessingOrchestrator**: Orchestrator coordination

### Integration Tests

#### `test_integration_pipeline.py`
End-to-end tests for the complete pipeline:
- **TestIntegrationPipeline**: Full pipeline processing
- **TestPipelineErrorHandling**: Error handling and edge cases
- **TestPipelinePerformance**: Performance characteristics

## Test Coverage Goals

- **Tools**: 95%+ coverage
- **Agents**: 90%+ coverage
- **Integration**: 85%+ coverage

## Running the Pipeline Manually

You can also test the pipeline directly in Python:

```python
from snippet_agents import SnippetProcessingOrchestrator

# Create orchestrator
orchestrator = SnippetProcessingOrchestrator()

# Process a file
results = orchestrator.process_file('/path/to/your/file.sql')

# Get summary
summary = orchestrator.get_results_summary()
print(f"Processed {summary['total_snippets']} snippets")
print(f"Valid: {summary['valid_snippets']}")
print(f"Categories: {summary['categories']}")

# Inspect individual snippets
for snippet in results:
    print(f"\nSnippet: {snippet.category}")
    print(f"Valid: {snippet.is_valid}")
    print(f"Explanation: {snippet.explanation}")
    print(f"Tags: {snippet.tags}")
```

## Starting the FastAPI Server

Once tests pass, you can start the server:

```bash
uvicorn main:app --reload --port 8001
```

Then test the API:

```bash
curl -X POST http://localhost:8001/process-document \
  -H "Content-Type: application/json" \
  -d '{"document_path": "/path/to/sqlSamples.sql"}'
```

## Debugging Tests

### Run with Verbose Output

```bash
pytest -vv
```

### Run with Print Statements

```bash
pytest -s
```

### Run with Debugger

```bash
pytest --pdb
```

### Run Specific Tests with Markers

```bash
pytest -m "not slow"
```

## Continuous Integration

For CI/CD pipelines, use:

```bash
pytest --tb=short --junit-xml=test-results.xml --cov=. --cov-report=xml
```

## Troubleshooting

### Import Errors

If you encounter import errors, ensure the virtual environment is activated and the package is in the Python path:

```bash
export PYTHONPATH="${PYTHONPATH}:/path/to/python-agent-service"
```

### Fixture Issues

If temporary files aren't being created, check that `/tmp` or the system temp directory is writable:

```bash
ls -la /tmp
```

### Test Timeouts

Some integration tests may take longer. Increase timeout:

```bash
pytest --timeout=300
```

## Next Steps

After tests pass:
1. Deploy the service to your environment
2. Connect the Next.js frontend to the API
3. Integrate with your database for persistent storage
4. Monitor performance and adjust extraction patterns as needed
