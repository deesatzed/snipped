"""
Snippet Repair Module - Phase 1 Implementation
Handles repair of common SQL extraction issues.
"""
import re
from typing import Tuple, List, Dict


class SnippetRepair:
    """Handles repair of invalid SQL snippets."""
    
    @staticmethod
    def balance_parentheses(code: str) -> Tuple[str, bool]:
        """
        Balance unmatched parentheses and brackets.
        Returns (fixed_code, was_modified)
        """
        open_parens = code.count('(') - code.count(')')
        open_brackets = code.count('[') - code.count(']')
        open_braces = code.count('{') - code.count('}')
        
        was_modified = False
        
        if open_parens > 0:
            code += ')' * open_parens
            was_modified = True
        elif open_parens < 0:
            # More closing than opening - try to remove excess closing
            code = code.rstrip(')')
            was_modified = True
        
        if open_brackets > 0:
            code += ']' * open_brackets
            was_modified = True
        elif open_brackets < 0:
            code = code.rstrip(']')
            was_modified = True
        
        if open_braces > 0:
            code += '}' * open_braces
            was_modified = True
        elif open_braces < 0:
            code = code.rstrip('}')
            was_modified = True
        
        return code, was_modified
    
    @staticmethod
    def remove_trailing_commas(code: str) -> Tuple[str, bool]:
        """Remove trailing commas that break SQL syntax."""
        original = code
        
        # Remove trailing comma before closing paren
        code = re.sub(r',\s*\)', ')', code)
        
        # Remove trailing comma at end of statement
        code = re.sub(r',\s*$', '', code, flags=re.MULTILINE)
        
        return code, code != original
    
    @staticmethod
    def fix_incomplete_subqueries(code: str) -> Tuple[str, bool]:
        """
        Detect and attempt to fix incomplete subqueries.
        E.g., "SELECT (SELECT ..." without closing paren
        """
        original = code
        
        # Pattern: SELECT with unclosed subquery
        if re.search(r'SELECT\s+\(SELECT', code, re.IGNORECASE):
            # Count parentheses
            open_count = code.count('(')
            close_count = code.count(')')
            
            if open_count > close_count:
                # Add missing closing parens
                code += ')' * (open_count - close_count)
        
        return code, code != original
    
    @staticmethod
    def fix_incomplete_ctes(code: str) -> Tuple[str, bool]:
        """
        Detect incomplete CTEs and attempt to complete them.
        E.g., "WITH cte AS (...)" without SELECT
        """
        original = code
        code_upper = code.upper()
        
        # If CTE but no SELECT/INSERT/UPDATE/DELETE after
        if 'WITH' in code_upper and not any(
            keyword in code_upper for keyword in ['SELECT', 'INSERT', 'UPDATE', 'DELETE']
        ):
            # Add a basic SELECT
            code = code.rstrip() + '\nSELECT *'
        
        return code, code != original
    
    @staticmethod
    def add_missing_from_clause(code: str) -> Tuple[str, bool]:
        """
        Detect SELECT without FROM and add placeholder if needed.
        """
        original = code
        code_upper = code.upper().strip()
        
        # SELECT without FROM (and not a constant/function call)
        if code_upper.startswith('SELECT') and 'FROM' not in code_upper:
            # Check if it's a valid SELECT without FROM (e.g., SELECT 1)
            if not re.search(r'SELECT\s+\d+\s*$', code_upper):
                if not re.search(r'SELECT\s+\w+\s*\(', code_upper):
                    # Likely incomplete, add FROM clause marker
                    code = code.rstrip() + '\nFROM table'
        
        return code, code != original
    
    @staticmethod
    def remove_comment_contamination(code: str) -> Tuple[str, bool]:
        """
        Remove commented-out SQL that might confuse validation.
        """
        original = code
        lines = code.split('\n')
        cleaned_lines = []
        
        for line in lines:
            # Skip lines that are purely comments
            stripped = line.strip()
            if stripped.startswith('--') or stripped.startswith('/*'):
                continue
            cleaned_lines.append(line)
        
        code = '\n'.join(cleaned_lines)
        return code, code != original
    
    @staticmethod
    def repair_snippet(code: str) -> Dict[str, any]:
        """
        Attempt to repair a snippet using all available strategies.
        Returns dict with repaired code, repairs applied, and success status.
        """
        original_code = code
        repairs_applied = []
        
        # Apply repairs in order of impact
        code, modified = SnippetRepair.remove_comment_contamination(code)
        if modified:
            repairs_applied.append('removed_comments')
        
        code, modified = SnippetRepair.remove_trailing_commas(code)
        if modified:
            repairs_applied.append('removed_trailing_commas')
        
        code, modified = SnippetRepair.fix_incomplete_subqueries(code)
        if modified:
            repairs_applied.append('fixed_incomplete_subqueries')
        
        code, modified = SnippetRepair.fix_incomplete_ctes(code)
        if modified:
            repairs_applied.append('fixed_incomplete_ctes')
        
        code, modified = SnippetRepair.balance_parentheses(code)
        if modified:
            repairs_applied.append('balanced_parentheses')
        
        code, modified = SnippetRepair.add_missing_from_clause(code)
        if modified:
            repairs_applied.append('added_from_clause')
        
        return {
            'original_code': original_code,
            'repaired_code': code,
            'repairs_applied': repairs_applied,
            'was_modified': len(repairs_applied) > 0,
            'repair_count': len(repairs_applied)
        }


class SnippetStatus:
    """Tracks snippet validation status with repair information."""
    
    VALID = 'valid'
    PARTIAL = 'partial'
    INVALID = 'invalid'
    
    @staticmethod
    def determine_status(
        is_valid: bool,
        repairs_applied: List[str],
        confidence: float = 1.0
    ) -> str:
        """
        Determine status based on validation and repairs.
        
        - valid: Passes validation without repairs
        - partial: Passes validation after repairs, or repairs applied but not fully valid
        - invalid: Cannot be repaired or validated
        """
        if is_valid and not repairs_applied:
            return SnippetStatus.VALID
        elif is_valid and repairs_applied:
            return SnippetStatus.PARTIAL
        elif repairs_applied and confidence >= 0.7:
            return SnippetStatus.PARTIAL
        else:
            return SnippetStatus.INVALID
