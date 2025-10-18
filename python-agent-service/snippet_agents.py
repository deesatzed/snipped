import json
from typing import List, Dict, Any
from dataclasses import dataclass, asdict
from snippet_tools import (
    FileReaderTool,
    SQLSnippetExtractor,
    CodeValidator,
    SnippetCategorizer,
    SnippetHasher,
)

@dataclass
class ProcessedSnippet:
    """Represents a fully processed snippet ready for storage."""
    original_code: str
    language: str
    is_valid: bool
    explanation: str
    category: str
    tags: List[str]
    hash: str
    source_file: str
    status: str = 'valid'
    repairs_applied: List[str] = None
    confidence: float = 1.0
    
    def __post_init__(self):
        if self.repairs_applied is None:
            self.repairs_applied = []
    
    def to_dict(self) -> Dict[str, Any]:
        return asdict(self)

class SnippetExtractionAgent:
    """Agent responsible for extracting snippets from source documents."""
    
    def __init__(self):
        self.file_reader = FileReaderTool()
        self.extractor = SQLSnippetExtractor()
    
    def extract_from_file(self, file_path: str) -> List[str]:
        """Extracts all snippets from a file."""
        print(f"[SnippetExtractionAgent] Reading file: {file_path}")
        
        try:
            content = self.file_reader.read_file(file_path)
            snippets = self.extractor.extract_all_snippets(content)
            
            print(f"[SnippetExtractionAgent] Extracted {len(snippets)} snippets")
            return snippets
        except Exception as e:
            print(f"[SnippetExtractionAgent] Error: {e}")
            return []

class SnippetEvaluationAgent:
    """Agent responsible for validating and analyzing snippets."""
    
    def __init__(self, enable_repairs: bool = True):
        self.validator = CodeValidator(enable_repairs=enable_repairs)
        self.enable_repairs = enable_repairs
    
    def evaluate(self, snippet: str) -> Dict[str, Any]:
        """Evaluates a snippet for validity and generates explanation."""
        print(f"[SnippetEvaluationAgent] Evaluating snippet (length: {len(snippet)})")
        
        validation = self.validator.validate(snippet)
        
        explanation = self._generate_explanation(snippet, validation)
        
        result = {
            'is_valid': validation['is_valid'],
            'language': validation['language'],
            'explanation': explanation,
            'status': validation.get('status', 'valid'),
            'repairs_applied': validation.get('repairs_applied', []),
            'confidence': validation.get('confidence', 1.0),
            'metadata': validation
        }
        
        status_str = result['status']
        if result['repairs_applied']:
            status_str += f" (repaired: {', '.join(result['repairs_applied'][:2])})"
        print(f"[SnippetEvaluationAgent] Validation complete: {status_str}")
        return result
    
    def _generate_explanation(self, snippet: str, validation: Dict) -> str:
        """Generates a human-readable explanation of what the snippet does."""
        code_upper = snippet.upper()
        
        if 'CREATE PROCEDURE' in code_upper or 'ALTER PROCEDURE' in code_upper:
            return "Stored procedure definition"
        elif 'WITH' in code_upper and 'AS' in code_upper:
            return "Common Table Expression (CTE) query"
        elif 'PIVOT' in code_upper:
            return "Data pivot operation to reshape results"
        elif 'FOR XML' in code_upper:
            return "String concatenation using FOR XML PATH"
        elif 'DROP TABLE' in code_upper and 'INTO' in code_upper:
            return "Temporary table creation and data staging"
        elif 'GROUP BY' in code_upper:
            return "Aggregation query with grouping"
        elif 'JOIN' in code_upper:
            return "Multi-table join operation"
        elif 'SELECT' in code_upper:
            return "Data retrieval query"
        else:
            return "SQL code snippet"

class SnippetCategorizationAgent:
    """Agent responsible for categorizing and tagging snippets."""
    
    def __init__(self):
        self.categorizer = SnippetCategorizer()
    
    def categorize(self, snippet: str) -> Dict[str, Any]:
        """Categorizes a snippet and extracts relevant tags."""
        print(f"[SnippetCategorizationAgent] Categorizing snippet")
        
        category = self.categorizer.categorize(snippet)
        tags = self.categorizer.extract_tags(snippet)
        
        result = {
            'category': category,
            'tags': tags
        }
        
        print(f"[SnippetCategorizationAgent] Category: {category}, Tags: {tags}")
        return result

class SnippetDeduplicationAgent:
    """Agent responsible for deduplication and storage preparation."""
    
    def __init__(self):
        self.hasher = SnippetHasher()
        self.existing_hashes = set()  # In production, query from database
    
    def process_for_storage(self, snippet: str, evaluation: Dict, categorization: Dict, source_file: str) -> ProcessedSnippet:
        """Prepares a snippet for storage with deduplication check."""
        print(f"[SnippetDeduplicationAgent] Processing snippet for storage")
        
        snippet_hash = self.hasher.generate_hash(snippet)
        
        if snippet_hash in self.existing_hashes:
            print(f"[SnippetDeduplicationAgent] Duplicate detected (hash: {snippet_hash})")
        else:
            print(f"[SnippetDeduplicationAgent] New snippet (hash: {snippet_hash})")
            self.existing_hashes.add(snippet_hash)
        
        processed = ProcessedSnippet(
            original_code=snippet,
            language=evaluation['language'],
            is_valid=evaluation['is_valid'],
            explanation=evaluation['explanation'],
            category=categorization['category'],
            tags=categorization['tags'],
            hash=snippet_hash,
            source_file=source_file,
            status=evaluation.get('status', 'valid'),
            repairs_applied=evaluation.get('repairs_applied', []),
            confidence=evaluation.get('confidence', 1.0)
        )
        
        return processed

class SnippetProcessingOrchestrator:
    """Orchestrator that coordinates all agents in the pipeline."""
    
    def __init__(self):
        self.extraction_agent = SnippetExtractionAgent()
        self.evaluation_agent = SnippetEvaluationAgent()
        self.categorization_agent = SnippetCategorizationAgent()
        self.deduplication_agent = SnippetDeduplicationAgent()
        self.processed_snippets: List[ProcessedSnippet] = []
    
    def process_file(self, file_path: str) -> List[ProcessedSnippet]:
        """Orchestrates the complete pipeline for a file."""
        print(f"\n[Orchestrator] Starting pipeline for: {file_path}\n")
        
        # Step 1: Extract snippets
        snippets = self.extraction_agent.extract_from_file(file_path)
        
        if not snippets:
            print("[Orchestrator] No snippets extracted. Pipeline complete.")
            return []
        
        # Step 2-4: Process each snippet through evaluation, categorization, and deduplication
        for i, snippet in enumerate(snippets, 1):
            print(f"\n[Orchestrator] Processing snippet {i}/{len(snippets)}")
            
            # Evaluate
            evaluation = self.evaluation_agent.evaluate(snippet)
            
            # Categorize
            categorization = self.categorization_agent.categorize(snippet)
            
            # Deduplicate and prepare for storage
            processed = self.deduplication_agent.process_for_storage(
                snippet,
                evaluation,
                categorization,
                file_path
            )
            
            self.processed_snippets.append(processed)
        
        print(f"\n[Orchestrator] Pipeline complete. Processed {len(self.processed_snippets)} snippets.\n")
        return self.processed_snippets
    
    def get_results_summary(self) -> Dict[str, Any]:
        """Returns a summary of processing results."""
        valid_count = sum(1 for s in self.processed_snippets if s.is_valid)
        
        categories = {}
        for snippet in self.processed_snippets:
            cat = snippet.category
            categories[cat] = categories.get(cat, 0) + 1
        
        return {
            'total_snippets': len(self.processed_snippets),
            'valid_snippets': valid_count,
            'invalid_snippets': len(self.processed_snippets) - valid_count,
            'categories': categories,
            'snippets': [s.to_dict() for s in self.processed_snippets]
        }
