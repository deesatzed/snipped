from fastapi import FastAPI
from pydantic import BaseModel
from typing import List, Dict, Any
from snippet_agents import SnippetProcessingOrchestrator

# Pydantic model for the request body
class DocumentRequest(BaseModel):
    document_path: str

class SnippetResponse(BaseModel):
    original_code: str
    language: str
    is_valid: bool
    explanation: str
    category: str
    tags: List[str]
    hash: str
    source_file: str

class ProcessingResponse(BaseModel):
    status: str
    total_snippets: int
    valid_snippets: int
    invalid_snippets: int
    categories: Dict[str, int]
    snippets: List[SnippetResponse]

# Create a FastAPI app instance
app = FastAPI(
    title="Snipperdoodle Agent Service",
    description="An AI agent service for processing and categorizing code snippets.",
    version="0.1.0",
)

# Initialize the orchestrator
orchestrator = SnippetProcessingOrchestrator()

@app.post("/process-document", response_model=ProcessingResponse)
async def process_document(request: DocumentRequest):
    """
    Processes a document and extracts, evaluates, and categorizes snippets.
    """
    print(f"Received request to process document: {request.document_path}")
    
    try:
        # Run the complete pipeline
        processed_snippets = orchestrator.process_file(request.document_path)
        summary = orchestrator.get_results_summary()
        
        return ProcessingResponse(
            status="success",
            total_snippets=summary['total_snippets'],
            valid_snippets=summary['valid_snippets'],
            invalid_snippets=summary['invalid_snippets'],
            categories=summary['categories'],
            snippets=[SnippetResponse(**s) for s in summary['snippets']]
        )
    except Exception as e:
        print(f"Error processing document: {e}")
        return ProcessingResponse(
            status="error",
            total_snippets=0,
            valid_snippets=0,
            invalid_snippets=0,
            categories={},
            snippets=[]
        )

@app.get("/")
async def root():
    return {"message": "Agno Agent Service is running."}

@app.get("/health")
async def health():
    return {"status": "healthy"}
