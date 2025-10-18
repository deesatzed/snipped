import pytest
import sys
import os

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))

from snippet_tools import (
    FileReaderTool,
    SQLSnippetExtractor,
    CodeValidator,
    SnippetCategorizer,
    SnippetHasher,
)

class TestFileReaderTool:
    """Tests for FileReaderTool."""
    
    def test_read_file_success(self, tmp_path):
        """Test reading a file successfully."""
        test_file = tmp_path / "test.sql"
        test_content = "SELECT * FROM users;"
        test_file.write_text(test_content)
        
        reader = FileReaderTool()
        result = reader.read_file(str(test_file))
        
        assert result == test_content
    
    def test_read_file_not_found(self):
        """Test reading a non-existent file."""
        reader = FileReaderTool()
        
        with pytest.raises(FileNotFoundError):
            reader.read_file("/nonexistent/path/file.sql")
    
    def test_split_by_delimiter(self):
        """Test splitting content by delimiter."""
        content = "SELECT * FROM users;\nGO\nSELECT * FROM orders;\nGO"
        reader = FileReaderTool()
        
        result = reader.split_by_delimiter(content, "GO")
        
        assert len(result) == 2
        assert "SELECT * FROM users" in result[0]
        assert "SELECT * FROM orders" in result[1]

class TestSQLSnippetExtractor:
    """Tests for SQLSnippetExtractor."""
    
    def test_extract_stored_procedures(self):
        """Test extracting stored procedure definitions."""
        content = """
        ALTER PROCEDURE [dbo].[GetUsers]
        AS
        BEGIN
            SELECT * FROM users;
        END
        GO
        """
        extractor = SQLSnippetExtractor()
        
        result = extractor.extract_stored_procedures(content)
        
        assert len(result) > 0
        assert any('PROCEDURE' in r.upper() for r in result)
    
    def test_extract_ctes(self):
        """Test extracting CTEs."""
        content = """
        WITH UserCTE AS (
            SELECT id, name FROM users
        )
        SELECT * FROM UserCTE;
        """
        extractor = SQLSnippetExtractor()
        
        result = extractor.extract_ctes(content)
        
        assert len(result) > 0
        assert any('WITH' in r.upper() for r in result)
    
    def test_extract_select_statements(self):
        """Test extracting SELECT statements."""
        content = """
        SELECT id, name FROM users WHERE active = 1;
        GO
        SELECT COUNT(*) FROM orders;
        """
        extractor = SQLSnippetExtractor()
        
        result = extractor.extract_select_statements(content)
        
        assert len(result) > 0
        assert any('SELECT' in r.upper() for r in result)
    
    def test_extract_temp_table_blocks(self):
        """Test extracting temporary table blocks."""
        content = """
        DROP TABLE IF EXISTS #tempUsers;
        SELECT * INTO #tempUsers FROM users WHERE active = 1;
        """
        extractor = SQLSnippetExtractor()
        
        result = extractor.extract_temp_table_blocks(content)
        
        assert len(result) > 0
    
    def test_extract_all_snippets(self):
        """Test extracting all types of snippets."""
        content = """
        WITH UserCTE AS (SELECT id FROM users)
        SELECT * FROM UserCTE;
        GO
        ALTER PROCEDURE GetData AS BEGIN SELECT 1; END
        GO
        SELECT * FROM orders;
        """
        extractor = SQLSnippetExtractor()
        
        result = extractor.extract_all_snippets(content)
        
        assert len(result) > 0

class TestCodeValidator:
    """Tests for CodeValidator."""
    
    def test_is_valid_sql_select(self):
        """Test validating a SELECT statement."""
        code = "SELECT * FROM users WHERE id = 1;"
        validator = CodeValidator()
        
        result = validator.is_valid_sql(code)
        
        assert result is True
    
    def test_is_valid_sql_invalid(self):
        """Test validating invalid SQL."""
        code = "INVALID SYNTAX HERE"
        validator = CodeValidator()
        
        result = validator.is_valid_sql(code)
        
        assert result is False
    
    def test_is_valid_sql_unbalanced_parens(self):
        """Test validating SQL with unbalanced parentheses."""
        code = "SELECT * FROM users WHERE (id = 1"
        validator = CodeValidator()
        
        result = validator.is_valid_sql(code)
        
        assert result is False
    
    def test_detect_language_sql(self):
        """Test detecting SQL language."""
        code = "SELECT * FROM users;"
        validator = CodeValidator()
        
        result = validator.detect_language(code)
        
        assert result == 'sql'
    
    def test_detect_language_python(self):
        """Test detecting Python language."""
        code = "def hello():\n    print('world')"
        validator = CodeValidator()
        
        result = validator.detect_language(code)
        
        assert result == 'python'
    
    def test_detect_language_javascript(self):
        """Test detecting JavaScript language."""
        code = "const x = 5; function test() { return x; }"
        validator = CodeValidator()
        
        result = validator.detect_language(code)
        
        assert result == 'javascript'
    
    def test_validate_returns_metadata(self):
        """Test that validate returns proper metadata."""
        code = "SELECT * FROM users;"
        validator = CodeValidator()
        
        result = validator.validate(code)
        
        assert 'is_valid' in result
        assert 'language' in result
        assert 'length' in result
        assert 'line_count' in result
        assert result['is_valid'] is True
        assert result['language'] == 'sql'

class TestSnippetCategorizer:
    """Tests for SnippetCategorizer."""
    
    def test_categorize_data_staging(self):
        """Test categorizing a data staging snippet."""
        code = "DROP TABLE IF EXISTS #temp; SELECT * INTO #temp FROM users;"
        categorizer = SnippetCategorizer()
        
        result = categorizer.categorize(code)
        
        assert result == 'data-staging'
    
    def test_categorize_reporting(self):
        """Test categorizing a reporting snippet."""
        code = "SELECT name, COUNT(*) FROM users GROUP BY name;"
        categorizer = SnippetCategorizer()
        
        result = categorizer.categorize(code)
        
        assert result in ['reporting', 'data-retrieval']
    
    def test_categorize_procedure(self):
        """Test categorizing a stored procedure."""
        code = "CREATE PROCEDURE GetUsers AS BEGIN SELECT * FROM users; END"
        categorizer = SnippetCategorizer()
        
        result = categorizer.categorize(code)
        
        assert result == 'procedure'
    
    def test_extract_tags(self):
        """Test extracting tags from code."""
        code = "SELECT * FROM users JOIN orders ON users.id = orders.user_id GROUP BY users.name;"
        categorizer = SnippetCategorizer()
        
        result = categorizer.extract_tags(code)
        
        assert 'join' in result
        assert 'aggregation' in result
    
    def test_extract_tags_cte(self):
        """Test extracting CTE tag."""
        code = "WITH UserCTE AS (SELECT * FROM users) SELECT * FROM UserCTE;"
        categorizer = SnippetCategorizer()
        
        result = categorizer.extract_tags(code)
        
        assert 'cte' in result

class TestSnippetHasher:
    """Tests for SnippetHasher."""
    
    def test_normalize_code(self):
        """Test normalizing code."""
        code = "SELECT   *   FROM   users  ;\n\n  WHERE id = 1"
        
        result = SnippetHasher.normalize_code(code)
        
        assert '\n\n' not in result
        assert '   ' not in result
    
    def test_generate_hash(self):
        """Test generating hash."""
        code = "SELECT * FROM users;"
        
        result = SnippetHasher.generate_hash(code)
        
        assert isinstance(result, str)
        assert len(result) == 64  # SHA-256 hex is 64 characters
    
    def test_generate_hash_consistency(self):
        """Test that same code generates same hash."""
        code = "SELECT * FROM users;"
        
        hash1 = SnippetHasher.generate_hash(code)
        hash2 = SnippetHasher.generate_hash(code)
        
        assert hash1 == hash2
    
    def test_generate_hash_whitespace_insensitive(self):
        """Test that whitespace doesn't affect hash."""
        code1 = "SELECT * FROM users;"
        code2 = "SELECT   *   FROM   users  ;"
        
        hash1 = SnippetHasher.generate_hash(code1)
        hash2 = SnippetHasher.generate_hash(code2)
        
        assert hash1 == hash2
    
    def test_generate_hash_different_code(self):
        """Test that different code generates different hash."""
        code1 = "SELECT * FROM users;"
        code2 = "SELECT * FROM orders;"
        
        hash1 = SnippetHasher.generate_hash(code1)
        hash2 = SnippetHasher.generate_hash(code2)
        
        assert hash1 != hash2

if __name__ == '__main__':
    pytest.main([__file__, '-v'])
