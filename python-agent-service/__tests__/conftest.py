"""
Pytest configuration and fixtures for snippet processing tests.
"""
import pytest
import tempfile
import os

@pytest.fixture
def temp_sql_file():
    """Create a temporary SQL file for testing."""
    with tempfile.NamedTemporaryFile(mode='w', suffix='.sql', delete=False) as f:
        f.write("""
        SELECT * FROM users;
        GO
        SELECT * FROM orders;
        """)
        temp_path = f.name
    
    yield temp_path
    
    # Cleanup
    if os.path.exists(temp_path):
        os.unlink(temp_path)

@pytest.fixture
def complex_sql_file():
    """Create a complex SQL file with multiple snippet types."""
    with tempfile.NamedTemporaryFile(mode='w', suffix='.sql', delete=False) as f:
        f.write("""
        -- Test file with multiple SQL patterns
        
        -- 1. Simple SELECT
        SELECT id, name FROM users WHERE active = 1;
        GO
        
        -- 2. CTE
        WITH ActiveUsers AS (
            SELECT id, name FROM users WHERE active = 1
        )
        SELECT * FROM ActiveUsers;
        GO
        
        -- 3. Stored Procedure
        CREATE PROCEDURE GetUserCount
        AS
        BEGIN
            SELECT COUNT(*) as user_count FROM users;
        END
        GO
        
        -- 4. Temp Table
        DROP TABLE IF EXISTS #temp_users;
        SELECT id, name INTO #temp_users FROM users;
        GO
        
        -- 5. JOIN
        SELECT u.id, u.name, o.order_id
        FROM users u
        INNER JOIN orders o ON u.id = o.user_id;
        GO
        """)
        temp_path = f.name
    
    yield temp_path
    
    # Cleanup
    if os.path.exists(temp_path):
        os.unlink(temp_path)

@pytest.fixture
def malformed_sql_file():
    """Create a file with malformed SQL."""
    with tempfile.NamedTemporaryFile(mode='w', suffix='.sql', delete=False) as f:
        f.write("""
        SELECT * FROM users WHERE (id = 1;
        GO
        INVALID SYNTAX HERE
        GO
        SELECT * FROM orders;
        """)
        temp_path = f.name
    
    yield temp_path
    
    # Cleanup
    if os.path.exists(temp_path):
        os.unlink(temp_path)

@pytest.fixture
def large_sql_file():
    """Create a large SQL file for performance testing."""
    with tempfile.NamedTemporaryFile(mode='w', suffix='.sql', delete=False) as f:
        for i in range(100):
            f.write(f"SELECT {i} as id FROM table_{i};\nGO\n")
        temp_path = f.name
    
    yield temp_path
    
    # Cleanup
    if os.path.exists(temp_path):
        os.unlink(temp_path)
