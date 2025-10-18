import re
import hashlib
from typing import Dict, List, Optional, Tuple
from dataclasses import dataclass
from snippet_repair import SnippetRepair, SnippetStatus

@dataclass
class SnippetMetadata:
    """Metadata for an extracted snippet."""
    content: str
    language: str
    is_valid: bool
    explanation: str
    category: str
    tags: List[str]
    hash: str

class FileReaderTool:
    """Tool to read and parse SQL files."""
    
    def read_file(self, file_path: str) -> str:
        """Reads and returns the content of the specified file."""
        try:
            with open(file_path, 'r', encoding='utf-8') as f:
                content = f.read()
            return content
        except FileNotFoundError:
            raise FileNotFoundError(f"File not found: {file_path}")
        except Exception as e:
            raise Exception(f"Error reading file: {e}")
    
    def split_by_delimiter(self, content: str, delimiter: str = "GO") -> List[str]:
        """Splits SQL content by delimiter (e.g., 'GO' for T-SQL)."""
        blocks = content.split(delimiter)
        return [block.strip() for block in blocks if block.strip()]

class SQLSnippetExtractor:
    """Tool to extract SQL snippets from raw content."""
    
    def extract_stored_procedures(self, content: str) -> List[str]:
        """Extracts stored procedure definitions."""
        pattern = r'(?i)(ALTER|CREATE)\s+PROCEDURE\s+.*?(?=\nGO\s*$|\nGO\s*\n|$)'
        matches = re.findall(pattern, content, re.MULTILINE | re.DOTALL)
        return [match for match in matches if match.strip()]
    
    def extract_ctes(self, content: str) -> List[str]:
        """Extracts Common Table Expressions (CTEs)."""
        pattern = r'(?i)WITH\s+\w+\s+AS\s*\(.*?\)\s*(?:,\s*\w+\s+AS\s*\(.*?\))*\s*(?:SELECT|INSERT|UPDATE|DELETE)'
        matches = re.findall(pattern, content, re.MULTILINE | re.DOTALL)
        return [match.strip() for match in matches if match.strip()]
    
    def extract_select_statements(self, content: str) -> List[str]:
        """Extracts standalone SELECT statements."""
        pattern = r'(?i)^SELECT\s+.*?(?=\n(?:GO|;|$))'
        matches = re.findall(pattern, content, re.MULTILINE | re.DOTALL)
        return [match.strip() for match in matches if match.strip()]
    
    def extract_temp_table_blocks(self, content: str) -> List[str]:
        """Extracts temporary table creation and population blocks."""
        pattern = r'(?i)(?:DROP TABLE IF EXISTS|if object_id.*?drop table).*?(?:SELECT.*?INTO\s+#\w+.*?)(?=\n(?:GO|;|$))'
        matches = re.findall(pattern, content, re.MULTILINE | re.DOTALL)
        return [match.strip() for match in matches if match.strip()]
    
    def extract_all_snippets(self, content: str) -> List[str]:
        """Extracts all types of snippets from content."""
        snippets = []
        snippets.extend(self.extract_stored_procedures(content))
        snippets.extend(self.extract_ctes(content))
        snippets.extend(self.extract_select_statements(content))
        snippets.extend(self.extract_temp_table_blocks(content))
        return list(set(snippets))  # Remove duplicates

class CodeValidator:
    """Tool to validate SQL code syntax and structure."""
    
    def __init__(self, enable_repairs: bool = True):
        """Initialize validator with optional repair capability."""
        self.enable_repairs = enable_repairs
    
    def is_valid_sql(self, code: str) -> bool:
        """Basic SQL syntax validation."""
        code_upper = code.upper().strip()
        
        # Check for common SQL keywords
        valid_starts = ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'WITH', 'CREATE', 'ALTER', 'DROP')
        if not code_upper.startswith(valid_starts):
            return False
        
        # Check for balanced parentheses
        if code.count('(') != code.count(')'):
            return False
        
        # Check for balanced brackets
        if code.count('[') != code.count(']'):
            return False
        
        return True
    
    def detect_language(self, code: str) -> str:
        """Detects the programming language of a code snippet."""
        code_upper = code.upper()
        
        if any(keyword in code_upper for keyword in ['SELECT', 'INSERT', 'UPDATE', 'DELETE', 'CREATE PROCEDURE', 'WITH']):
            return 'sql'
        elif 'def ' in code or 'import ' in code:
            return 'python'
        elif 'function ' in code or 'const ' in code or 'let ' in code:
            return 'javascript'
        else:
            return 'unknown'
    
    def validate(self, code: str) -> Dict[str, any]:
        """Validates code and returns metadata, with optional repair."""
        original_code = code
        repairs_applied = []
        was_repaired = False
        
        # Attempt repairs if enabled
        if self.enable_repairs:
            repair_result = SnippetRepair.repair_snippet(code)
            if repair_result['was_modified']:
                code = repair_result['repaired_code']
                repairs_applied = repair_result['repairs_applied']
                was_repaired = True
        
        is_valid = self.is_valid_sql(code)
        status = SnippetStatus.determine_status(is_valid, repairs_applied)
        
        return {
            'is_valid': is_valid,
            'language': self.detect_language(code),
            'length': len(code),
            'line_count': code.count('\n') + 1,
            'original_code': original_code,
            'repaired_code': code if was_repaired else original_code,
            'repairs_applied': repairs_applied,
            'was_repaired': was_repaired,
            'status': status,
            'confidence': 1.0 if not repairs_applied else (0.9 if len(repairs_applied) == 1 else 0.8)
        }

class SnippetCategorizer:
    """Tool to categorize snippets based on content analysis."""
    
    CATEGORIES = {
        'data-staging': ['#', 'INTO', 'TEMP', 'DROP TABLE'],
        'reporting': ['SELECT', 'GROUP BY', 'PIVOT', 'FOR XML'],
        'data-retrieval': ['SELECT', 'FROM', 'JOIN', 'WHERE'],
        'data-manipulation': ['INSERT', 'UPDATE', 'DELETE'],
        'procedure': ['CREATE PROCEDURE', 'ALTER PROCEDURE'],
        'cte': ['WITH', 'AS ('],
        'string-manipulation': ['FOR XML', 'STRING_AGG', 'STUFF', 'REPLACE'],
    }
    
    def categorize(self, code: str) -> str:
        """Categorizes a snippet based on keywords."""
        code_upper = code.upper()
        
        for category, keywords in self.CATEGORIES.items():
            if all(keyword in code_upper for keyword in keywords[:1]):  # Match at least first keyword
                return category
        
        return 'general'
    
    def extract_tags(self, code: str) -> List[str]:
        """Extracts relevant tags from code."""
        tags = []
        code_upper = code.upper()
        
        keyword_tags = {
            'JOIN': 'join',
            'GROUP BY': 'aggregation',
            'PIVOT': 'pivot',
            'CTE': 'cte',
            'TEMP': 'temporary-table',
            'PROCEDURE': 'stored-procedure',
            'FOR XML': 'string-concat',
        }
        
        for keyword, tag in keyword_tags.items():
            if keyword in code_upper:
                tags.append(tag)
        
        return list(set(tags))

class SnippetHasher:
    """Tool to generate unique hashes for snippets."""
    
    @staticmethod
    def normalize_code(code: str) -> str:
        """Normalizes code for hashing (removes whitespace variations)."""
        lines = code.split('\n')
        normalized = '\n'.join(line.strip() for line in lines if line.strip())
        return normalized.lower()
    
    @staticmethod
    def generate_hash(code: str) -> str:
        """Generates a SHA-256 hash of normalized code."""
        normalized = SnippetHasher.normalize_code(code)
        return hashlib.sha256(normalized.encode()).hexdigest()
