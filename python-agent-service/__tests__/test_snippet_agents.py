import pytest
import sys
import os
import tempfile

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))

from snippet_agents import (
    SnippetExtractionAgent,
    SnippetEvaluationAgent,
    SnippetCategorizationAgent,
    SnippetDeduplicationAgent,
    SnippetProcessingOrchestrator,
    ProcessedSnippet,
)

class TestSnippetExtractionAgent:
    """Tests for SnippetExtractionAgent."""
    
    def test_extract_from_file(self, tmp_path):
        """Test extracting snippets from a file."""
        test_file = tmp_path / "test.sql"
        test_content = """
        SELECT * FROM users;
        GO
        SELECT * FROM orders;
        """
        test_file.write_text(test_content)
        
        agent = SnippetExtractionAgent()
        result = agent.extract_from_file(str(test_file))
        
        assert len(result) > 0
        assert any('SELECT' in r.upper() for r in result)
    
    def test_extract_from_nonexistent_file(self):
        """Test extracting from non-existent file."""
        agent = SnippetExtractionAgent()
        result = agent.extract_from_file("/nonexistent/file.sql")
        
        assert result == []

class TestSnippetEvaluationAgent:
    """Tests for SnippetEvaluationAgent."""
    
    def test_evaluate_valid_select(self):
        """Test evaluating a valid SELECT statement."""
        snippet = "SELECT * FROM users WHERE id = 1;"
        agent = SnippetEvaluationAgent()
        
        result = agent.evaluate(snippet)
        
        assert result['is_valid'] is True
        assert result['language'] == 'sql'
        assert 'explanation' in result
    
    def test_evaluate_stored_procedure(self):
        """Test evaluating a stored procedure."""
        snippet = "CREATE PROCEDURE GetUsers AS BEGIN SELECT * FROM users; END"
        agent = SnippetEvaluationAgent()
        
        result = agent.evaluate(snippet)
        
        assert 'Stored procedure' in result['explanation']
    
    def test_evaluate_cte(self):
        """Test evaluating a CTE."""
        snippet = "WITH UserCTE AS (SELECT * FROM users) SELECT * FROM UserCTE;"
        agent = SnippetEvaluationAgent()
        
        result = agent.evaluate(snippet)
        
        assert 'CTE' in result['explanation']
    
    def test_evaluate_pivot(self):
        """Test evaluating a PIVOT query."""
        snippet = "SELECT * FROM (SELECT id, name FROM users) PIVOT (COUNT(id) FOR name IN ('John', 'Jane'))"
        agent = SnippetEvaluationAgent()
        
        result = agent.evaluate(snippet)
        
        assert 'pivot' in result['explanation'].lower()
    
    def test_evaluate_join(self):
        """Test evaluating a JOIN query."""
        snippet = "SELECT * FROM users JOIN orders ON users.id = orders.user_id;"
        agent = SnippetEvaluationAgent()
        
        result = agent.evaluate(snippet)
        
        assert 'join' in result['explanation'].lower()

class TestSnippetCategorizationAgent:
    """Tests for SnippetCategorizationAgent."""
    
    def test_categorize_data_staging(self):
        """Test categorizing a data staging snippet."""
        snippet = "DROP TABLE IF EXISTS #temp; SELECT * INTO #temp FROM users;"
        agent = SnippetCategorizationAgent()
        
        result = agent.categorize(snippet)
        
        assert result['category'] == 'data-staging'
    
    def test_categorize_procedure(self):
        """Test categorizing a stored procedure."""
        snippet = "CREATE PROCEDURE GetUsers AS BEGIN SELECT * FROM users; END"
        agent = SnippetCategorizationAgent()
        
        result = agent.categorize(snippet)
        
        assert result['category'] == 'procedure'
    
    def test_categorize_cte(self):
        """Test categorizing a CTE."""
        snippet = "WITH UserCTE AS (SELECT * FROM users) SELECT * FROM UserCTE;"
        agent = SnippetCategorizationAgent()
        
        result = agent.categorize(snippet)
        
        assert result['category'] == 'cte'
    
    def test_extract_tags(self):
        """Test extracting tags."""
        snippet = "SELECT * FROM users JOIN orders ON users.id = orders.user_id GROUP BY users.name;"
        agent = SnippetCategorizationAgent()
        
        result = agent.categorize(snippet)
        
        assert 'join' in result['tags']
        assert 'aggregation' in result['tags']

class TestSnippetDeduplicationAgent:
    """Tests for SnippetDeduplicationAgent."""
    
    def test_process_for_storage(self):
        """Test processing snippet for storage."""
        snippet = "SELECT * FROM users;"
        evaluation = {
            'is_valid': True,
            'language': 'sql',
            'explanation': 'Data retrieval query'
        }
        categorization = {
            'category': 'data-retrieval',
            'tags': ['select']
        }
        
        agent = SnippetDeduplicationAgent()
        result = agent.process_for_storage(snippet, evaluation, categorization, "test.sql")
        
        assert isinstance(result, ProcessedSnippet)
        assert result.original_code == snippet
        assert result.language == 'sql'
        assert result.is_valid is True
        assert result.category == 'data-retrieval'
        assert len(result.hash) == 64  # SHA-256
    
    def test_duplicate_detection(self):
        """Test duplicate detection."""
        snippet = "SELECT * FROM users;"
        evaluation = {
            'is_valid': True,
            'language': 'sql',
            'explanation': 'Query'
        }
        categorization = {
            'category': 'data-retrieval',
            'tags': []
        }
        
        agent = SnippetDeduplicationAgent()
        
        # Process first time
        result1 = agent.process_for_storage(snippet, evaluation, categorization, "test.sql")
        
        # Process second time (duplicate)
        result2 = agent.process_for_storage(snippet, evaluation, categorization, "test.sql")
        
        # Hashes should be identical
        assert result1.hash == result2.hash

class TestSnippetProcessingOrchestrator:
    """Tests for SnippetProcessingOrchestrator."""
    
    def test_process_file_complete_pipeline(self, tmp_path):
        """Test complete pipeline processing."""
        test_file = tmp_path / "test.sql"
        test_content = """
        SELECT * FROM users;
        GO
        WITH UserCTE AS (SELECT id FROM users)
        SELECT * FROM UserCTE;
        GO
        CREATE PROCEDURE GetUsers AS BEGIN SELECT * FROM users; END
        """
        test_file.write_text(test_content)
        
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file(str(test_file))
        
        assert len(result) > 0
        assert all(isinstance(s, ProcessedSnippet) for s in result)
    
    def test_get_results_summary(self, tmp_path):
        """Test getting results summary."""
        test_file = tmp_path / "test.sql"
        test_content = """
        SELECT * FROM users;
        GO
        CREATE PROCEDURE GetUsers AS BEGIN SELECT * FROM users; END
        """
        test_file.write_text(test_content)
        
        orchestrator = SnippetProcessingOrchestrator()
        orchestrator.process_file(str(test_file))
        summary = orchestrator.get_results_summary()
        
        assert 'total_snippets' in summary
        assert 'valid_snippets' in summary
        assert 'categories' in summary
        assert summary['total_snippets'] > 0
    
    def test_process_empty_file(self, tmp_path):
        """Test processing an empty file."""
        test_file = tmp_path / "empty.sql"
        test_file.write_text("")
        
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file(str(test_file))
        
        assert result == []
    
    def test_process_nonexistent_file(self):
        """Test processing non-existent file."""
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file("/nonexistent/file.sql")
        
        assert result == []

class TestProcessedSnippetDataclass:
    """Tests for ProcessedSnippet dataclass."""
    
    def test_to_dict(self):
        """Test converting ProcessedSnippet to dictionary."""
        snippet = ProcessedSnippet(
            original_code="SELECT * FROM users;",
            language="sql",
            is_valid=True,
            explanation="Data retrieval",
            category="data-retrieval",
            tags=["select"],
            hash="abc123",
            source_file="test.sql"
        )
        
        result = snippet.to_dict()
        
        assert isinstance(result, dict)
        assert result['language'] == 'sql'
        assert result['is_valid'] is True
        assert result['tags'] == ['select']

if __name__ == '__main__':
    pytest.main([__file__, '-v'])
