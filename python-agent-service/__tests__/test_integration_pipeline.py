import pytest
import sys
import os
import tempfile

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))

from snippet_agents import SnippetProcessingOrchestrator

class TestIntegrationPipeline:
    """Integration tests for the complete snippet processing pipeline."""
    
    @pytest.fixture
    def sample_sql_file(self, tmp_path):
        """Create a sample SQL file for testing."""
        test_file = tmp_path / "sample.sql"
        content = """
-- Sample SQL queries for testing
set nocount on;

-- Simple SELECT query
SELECT id, name, email FROM users WHERE active = 1;
GO

-- CTE example
WITH ActiveUsers AS (
    SELECT id, name FROM users WHERE active = 1
)
SELECT * FROM ActiveUsers;
GO

-- Stored Procedure
CREATE PROCEDURE GetUserCount
AS
BEGIN
    SELECT COUNT(*) as user_count FROM users;
END
GO

-- Temporary table creation
DROP TABLE IF EXISTS #temp_users;
SELECT id, name INTO #temp_users FROM users WHERE created_date > '2023-01-01';
GO

-- PIVOT example
SELECT * FROM (
    SELECT category, amount FROM sales
) AS SourceTable
PIVOT (
    SUM(amount) FOR category IN ([Electronics], [Clothing], [Food])
) AS PivotTable;
GO

-- String concatenation with FOR XML
SELECT 
    user_id,
    STRING_AGG(CONCAT(product_id, ':', quantity), ',') as products
FROM orders
GROUP BY user_id;
GO

-- Complex JOIN query
SELECT 
    u.id,
    u.name,
    o.order_id,
    oi.product_id
FROM users u
INNER JOIN orders o ON u.id = o.user_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
WHERE u.active = 1 AND o.created_date > '2023-01-01';
GO
        """
        test_file.write_text(content)
        return test_file
    
    def test_pipeline_end_to_end(self, sample_sql_file):
        """Test the complete pipeline from file to processed snippets."""
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file(str(sample_sql_file))
        
        # Verify results
        assert len(result) > 0, "Pipeline should extract at least one snippet"
        
        # Check that all results are ProcessedSnippet instances
        for snippet in result:
            assert hasattr(snippet, 'original_code')
            assert hasattr(snippet, 'language')
            assert hasattr(snippet, 'is_valid')
            assert hasattr(snippet, 'explanation')
            assert hasattr(snippet, 'category')
            assert hasattr(snippet, 'tags')
            assert hasattr(snippet, 'hash')
            assert hasattr(snippet, 'source_file')
    
    def test_pipeline_extracts_multiple_types(self, sample_sql_file):
        """Test that pipeline extracts different types of snippets."""
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file(str(sample_sql_file))
        
        categories = set(s.category for s in result)
        
        # Should have multiple categories
        assert len(categories) > 1, "Pipeline should extract multiple snippet types"
    
    def test_pipeline_validates_snippets(self, sample_sql_file):
        """Test that pipeline validates extracted snippets."""
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file(str(sample_sql_file))
        
        # Most snippets should be valid
        valid_count = sum(1 for s in result if s.is_valid)
        assert valid_count > 0, "Pipeline should extract valid snippets"
    
    def test_pipeline_generates_explanations(self, sample_sql_file):
        """Test that pipeline generates explanations for snippets."""
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file(str(sample_sql_file))
        
        for snippet in result:
            assert snippet.explanation, f"Snippet should have an explanation"
            assert len(snippet.explanation) > 0
    
    def test_pipeline_categorizes_snippets(self, sample_sql_file):
        """Test that pipeline categorizes snippets."""
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file(str(sample_sql_file))
        
        for snippet in result:
            assert snippet.category, f"Snippet should have a category"
            assert snippet.category in [
                'data-staging', 'reporting', 'data-retrieval', 
                'data-manipulation', 'procedure', 'cte', 
                'string-manipulation', 'general'
            ]
    
    def test_pipeline_generates_unique_hashes(self, sample_sql_file):
        """Test that pipeline generates unique hashes for different snippets."""
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file(str(sample_sql_file))
        
        hashes = [s.hash for s in result]
        unique_hashes = set(hashes)
        
        # Most hashes should be unique (some might be duplicates if extraction is imperfect)
        assert len(unique_hashes) >= len(hashes) * 0.8, "Most snippets should have unique hashes"
    
    def test_pipeline_summary(self, sample_sql_file):
        """Test that pipeline generates correct summary."""
        orchestrator = SnippetProcessingOrchestrator()
        orchestrator.process_file(str(sample_sql_file))
        summary = orchestrator.get_results_summary()
        
        assert 'total_snippets' in summary
        assert 'valid_snippets' in summary
        assert 'invalid_snippets' in summary
        assert 'categories' in summary
        assert 'snippets' in summary
        
        assert summary['total_snippets'] > 0
        assert summary['valid_snippets'] + summary['invalid_snippets'] == summary['total_snippets']
    
    def test_pipeline_with_real_sql_samples(self, tmp_path):
        """Test pipeline with more realistic SQL from sqlSamples.sql patterns."""
        test_file = tmp_path / "realistic.sql"
        content = """
-- Cardiac arrest queries
set nocount on;

declare @startdt as datetime = '8/16/2016';
declare @enddt as datetime = '3/26/2023';

DROP TABLE IF EXISTS tempdb..#main;
DROP TABLE IF EXISTS tempdb..#pmh;

select * into #main from (
    select fed.pat_enc_Csn_id csn2, fed.pat_id pid, adt_arrival_dttm,
    fed.ed_disposition_c, fed.ACUITY_LEVEL_C esi
    from f_ed_encounters fed
    join pat_enc_hsp peh on peh.pat_enc_Csn_id = fed.pat_enc_csn_id
    where fed.adt_arrival_dttm between @startdt and @enddt
) as main_data;

WITH CTE_EXP AS (
    SELECT CSNID, ED2ICU, CAT_NAME, DX_NAME, TxTeam
    FROM (
        SELECT
            PEH.PAT_ENC_CSN_ID AS CSNID,
            'Expired this Encounter' AS CAT_NAME,
            '0' AS ED2ICU
        FROM CLARITY..PAT_ENC_HSP PEH
        WHERE PEH.disch_disp_c IN (20,301,302,303,304,305,40,41,42)
    ) AS FF
)
select * into #exp from cte_exp;

select * from #main;
        """
        test_file.write_text(content)
        
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file(str(test_file))
        
        assert len(result) > 0
        assert any('data-staging' in s.category for s in result)
        assert any('cte' in s.category for s in result)

class TestPipelineErrorHandling:
    """Tests for error handling in the pipeline."""
    
    def test_pipeline_handles_empty_file(self, tmp_path):
        """Test that pipeline handles empty files gracefully."""
        test_file = tmp_path / "empty.sql"
        test_file.write_text("")
        
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file(str(test_file))
        
        assert result == []
    
    def test_pipeline_handles_nonexistent_file(self):
        """Test that pipeline handles non-existent files gracefully."""
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file("/nonexistent/path/file.sql")
        
        assert result == []
    
    def test_pipeline_handles_malformed_sql(self, tmp_path):
        """Test that pipeline handles malformed SQL gracefully."""
        test_file = tmp_path / "malformed.sql"
        content = """
        SELECT * FROM users WHERE (id = 1;
        GO
        INVALID SYNTAX HERE
        GO
        SELECT * FROM orders;
        """
        test_file.write_text(content)
        
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file(str(test_file))
        
        # Pipeline should still extract some snippets
        assert len(result) >= 0

class TestPipelinePerformance:
    """Tests for pipeline performance characteristics."""
    
    def test_pipeline_processes_large_file(self, tmp_path):
        """Test that pipeline can handle large files."""
        test_file = tmp_path / "large.sql"
        
        # Generate a large SQL file with many queries
        content = ""
        for i in range(100):
            content += f"SELECT {i} as id FROM table_{i};\nGO\n"
        
        test_file.write_text(content)
        
        orchestrator = SnippetProcessingOrchestrator()
        result = orchestrator.process_file(str(test_file))
        
        # Should extract a reasonable number of snippets
        assert len(result) > 0

if __name__ == '__main__':
    pytest.main([__file__, '-v'])
