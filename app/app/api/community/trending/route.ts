

import { NextRequest, NextResponse } from 'next/server'

export async function GET(request: NextRequest) {
  try {
    // Mock trending snippets data
    const trendingSnippets = [
      {
        id: 'trending-1',
        title: 'Advanced JSON Parsing in SQL Server',
        description: 'Extract and manipulate JSON data using OPENJSON and JSON_VALUE functions.',
        content: `SELECT 
    JSON_VALUE(json_data, '$.name') as Name,
    JSON_VALUE(json_data, '$.age') as Age,
    JSON_QUERY(json_data, '$.address') as Address
FROM users 
WHERE JSON_VALUE(json_data, '$.active') = 'true'`,
        fileName: 'json_parsing.sql',
        fileSize: 1024,
        sqlDialect: 'T-SQL',
        author: 'JsonMaster',
        authorAvatar: '/avatars/json-master.jpg',
        githubProfile: 'https://github.com/jsonmaster',
        likes: 234,
        shares: 45,
        forks: 12,
        downloads: 567,
        rating: 4.8,
        ratingCount: 89,
        viewCount: 1234,
        isPublic: true,
        createdAt: new Date('2024-01-10'),
        updatedAt: new Date('2024-01-10'),
        uploadedAt: new Date('2024-01-10'),
        lastViewed: new Date('2024-01-10'),
        analysisStatus: 'completed',
        comments: [],
        collections: [],
        versions: [],
        discussions: []
      },
      {
        id: 'trending-2',
        title: 'Recursive CTE for Hierarchical Data',
        description: 'Build organizational charts and tree structures using recursive Common Table Expressions.',
        content: `WITH OrgHierarchy AS (
    -- Anchor: Top level managers
    SELECT EmployeeID, Name, ManagerID, 0 as Level, 
           CAST(Name as NVARCHAR(MAX)) as Path
    FROM Employees 
    WHERE ManagerID IS NULL
    
    UNION ALL
    
    -- Recursive: Direct reports
    SELECT e.EmployeeID, e.Name, e.ManagerID, oh.Level + 1,
           CAST(oh.Path + ' -> ' + e.Name as NVARCHAR(MAX))
    FROM Employees e
    INNER JOIN OrgHierarchy oh ON e.ManagerID = oh.EmployeeID
)
SELECT * FROM OrgHierarchy
ORDER BY Level, Name`,
        fileName: 'recursive_hierarchy.sql',
        fileSize: 2048,
        sqlDialect: 'T-SQL',
        author: 'HierarchyPro',
        authorAvatar: '/avatars/hierarchy-pro.jpg',
        likes: 189,
        shares: 67,
        forks: 23,
        downloads: 445,
        rating: 4.7,
        ratingCount: 76,
        viewCount: 998,
        isPublic: true,
        createdAt: new Date('2024-01-09'),
        updatedAt: new Date('2024-01-09'),
        uploadedAt: new Date('2024-01-09'),
        lastViewed: new Date('2024-01-09'),
        analysisStatus: 'completed',
        comments: [],
        collections: [],
        versions: [],
        discussions: []
      },
      {
        id: 'trending-3',
        title: 'Performance-Optimized Pagination',
        description: 'Efficient pagination technique using OFFSET/FETCH with proper indexing strategy.',
        content: `-- Efficient pagination with bookmark method
DECLARE @PageSize INT = 20
DECLARE @LastId INT = 0  -- From previous page

SELECT TOP (@PageSize) 
    ProductID, ProductName, Price, CategoryID
FROM Products 
WHERE ProductID > @LastId
    AND CategoryID = @CategoryFilter
ORDER BY ProductID
OPTION (RECOMPILE)

-- Alternative OFFSET/FETCH for known page numbers
SELECT ProductID, ProductName, Price, CategoryID
FROM Products 
WHERE CategoryID = @CategoryFilter
ORDER BY ProductID
OFFSET (@PageNumber - 1) * @PageSize ROWS
FETCH NEXT @PageSize ROWS ONLY`,
        fileName: 'efficient_pagination.sql',
        fileSize: 1536,
        sqlDialect: 'T-SQL',
        author: 'PerformanceGuru',
        authorAvatar: '/avatars/performance-guru.jpg',
        likes: 345,
        shares: 89,
        forks: 34,
        downloads: 789,
        rating: 4.9,
        ratingCount: 123,
        viewCount: 1567,
        isPublic: true,
        createdAt: new Date('2024-01-08'),
        updatedAt: new Date('2024-01-08'),
        uploadedAt: new Date('2024-01-08'),
        lastViewed: new Date('2024-01-08'),
        analysisStatus: 'completed',
        comments: [],
        collections: [],
        versions: [],
        discussions: []
      },
      {
        id: 'trending-4',
        title: 'Dynamic Pivot with Unknown Columns',
        description: 'Create pivot tables when column names are not known at compile time.',
        content: `DECLARE @sql NVARCHAR(MAX) = N''
DECLARE @columns NVARCHAR(MAX) = N''

-- Get unique pivot columns dynamically
SELECT @columns = STRING_AGG(QUOTENAME(Category), ',') 
FROM (SELECT DISTINCT Category FROM Sales) as categories

-- Build dynamic pivot query
SET @sql = N'
SELECT ProductName, ' + @columns + N'
FROM (
    SELECT ProductName, Category, Amount
    FROM Sales s
    INNER JOIN Products p ON s.ProductID = p.ProductID
) as src
PIVOT (
    SUM(Amount) FOR Category IN (' + @columns + N')
) as pvt
ORDER BY ProductName'

EXEC sp_executesql @sql`,
        fileName: 'dynamic_pivot.sql',
        fileSize: 1280,
        sqlDialect: 'T-SQL',
        author: 'PivotExpert',
        authorAvatar: '/avatars/pivot-expert.jpg',
        likes: 167,
        shares: 43,
        forks: 18,
        downloads: 234,
        rating: 4.6,
        ratingCount: 67,
        viewCount: 889,
        isPublic: true,
        createdAt: new Date('2024-01-07'),
        updatedAt: new Date('2024-01-07'),
        uploadedAt: new Date('2024-01-07'),
        lastViewed: new Date('2024-01-07'),
        analysisStatus: 'completed',
        comments: [],
        collections: [],
        versions: [],
        discussions: []
      },
      {
        id: 'trending-5',
        title: 'Temporal Tables for Data Auditing',
        description: 'Implement automatic change tracking using SQL Server temporal tables.',
        content: `-- Create temporal table for audit trail
CREATE TABLE Employees (
    EmployeeID INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,
    Position NVARCHAR(50) NOT NULL,
    Salary DECIMAL(10,2) NOT NULL,
    Department NVARCHAR(50) NOT NULL,
    
    -- System-versioned columns
    SysStartTime DATETIME2 GENERATED ALWAYS AS ROW START NOT NULL,
    SysEndTime DATETIME2 GENERATED ALWAYS AS ROW END NOT NULL,
    PERIOD FOR SYSTEM_TIME (SysStartTime, SysEndTime)
)
WITH (SYSTEM_VERSIONING = ON (HISTORY_TABLE = dbo.EmployeesHistory))

-- Query historical data
SELECT e.Name, e.Position, e.Salary, e.SysStartTime, e.SysEndTime
FROM Employees FOR SYSTEM_TIME ALL e
WHERE e.EmployeeID = 123
ORDER BY e.SysStartTime DESC`,
        fileName: 'temporal_tables.sql',
        fileSize: 1792,
        sqlDialect: 'T-SQL',
        author: 'TemporalTech',
        authorAvatar: '/avatars/temporal-tech.jpg',
        likes: 278,
        shares: 56,
        forks: 29,
        downloads: 456,
        rating: 4.8,
        ratingCount: 89,
        viewCount: 1123,
        isPublic: true,
        createdAt: new Date('2024-01-06'),
        updatedAt: new Date('2024-01-06'),
        uploadedAt: new Date('2024-01-06'),
        lastViewed: new Date('2024-01-06'),
        analysisStatus: 'completed',
        comments: [],
        collections: [],
        versions: [],
        discussions: []
      },
      {
        id: 'trending-6',
        title: 'Advanced Error Handling Pattern',
        description: 'Comprehensive error handling in stored procedures with logging.',
        content: `CREATE PROCEDURE usp_SafeDataUpdate
    @ProductID INT,
    @NewPrice DECIMAL(10,2)
AS
BEGIN
    SET NOCOUNT ON
    
    BEGIN TRY
        BEGIN TRANSACTION
        
        -- Validation
        IF NOT EXISTS (SELECT 1 FROM Products WHERE ProductID = @ProductID)
            THROW 50001, 'Product not found', 1
            
        IF @NewPrice <= 0
            THROW 50002, 'Price must be positive', 1
        
        -- Business logic
        UPDATE Products 
        SET Price = @NewPrice, LastModified = GETDATE()
        WHERE ProductID = @ProductID
        
        -- Audit log
        INSERT INTO PriceChangeLog (ProductID, OldPrice, NewPrice, ChangedBy, ChangeDate)
        SELECT @ProductID, 
               (SELECT Price FROM Products WHERE ProductID = @ProductID),
               @NewPrice, 
               SUSER_SNAME(), 
               GETDATE()
        
        COMMIT TRANSACTION
        
        RETURN 0 -- Success
        
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION
            
        -- Log error
        INSERT INTO ErrorLog (ErrorMessage, ErrorSeverity, ErrorState, ProcedureName, LineNumber, LogDate)
        VALUES (ERROR_MESSAGE(), ERROR_SEVERITY(), ERROR_STATE(), 
                ERROR_PROCEDURE(), ERROR_LINE(), GETDATE())
        
        -- Re-throw error
        THROW
        
    END CATCH
END`,
        fileName: 'error_handling_pattern.sql',
        fileSize: 2304,
        sqlDialect: 'T-SQL',
        author: 'ErrorHandler',
        authorAvatar: '/avatars/error-handler.jpg',
        likes: 312,
        shares: 78,
        forks: 45,
        downloads: 623,
        rating: 4.9,
        ratingCount: 145,
        viewCount: 1789,
        isPublic: true,
        createdAt: new Date('2024-01-05'),
        updatedAt: new Date('2024-01-05'),
        uploadedAt: new Date('2024-01-05'),
        lastViewed: new Date('2024-01-05'),
        analysisStatus: 'completed',
        comments: [],
        collections: [],
        versions: [],
        discussions: []
      }
    ]
    
    return NextResponse.json(trendingSnippets)
  } catch (error) {
    console.error('Error fetching trending snippets:', error)
    return NextResponse.json({ error: 'Failed to fetch trending snippets' }, { status: 500 })
  }
}

