from agno import Agent, Team
from agno.models import OpenAI

# This file will define the agents responsible for processing snippets.
# We will use a declarative approach as supported by the Agno framework.

# TODO: Replace with your actual OpenAI model and API key (from environment variables)
llm = OpenAI(model="gpt-4-turbo-preview")

# 1. Snippet Extraction Agent
# This agent will be responsible for reading a document and extracting code snippets.
extraction_agent = Agent(
    model=llm,
    description="You are an expert at identifying and extracting code snippets from unstructured documents. You will be given the content of a file and must return all distinct code blocks.",
    # tools=[FileReaderTool()] # Example tool to be created in tools.py
)

# 2. Snippet Evaluation Agent
# This agent will validate the syntax and determine the language of a snippet.
evaluation_agent = Agent(
    model=llm,
    description="You are a code analysis expert. You will receive a code snippet, identify its programming language, and check it for syntactical correctness.",
    # tools=[CodeSyntaxCheckerTool()] # Example tool
)

# 3. Snippet Categorization Agent
# This agent will assign categories and tags to a snippet.
categorization_agent = Agent(
    model=llm,
    description="You are a software librarian. You will receive a code snippet and its description, and you must assign it a relevant category and keyword tags.",
    # knowledge=[CategoriesKnowledgeBase()] # Example knowledge source
)

# 4. Orchestrator Team
# This 'Team' will manage the workflow, passing the document/snippets between the specialist agents.
snippet_processing_team = Team(
    name="Snippet Processing Team",
    agents=[
        extraction_agent,
        evaluation_agent,
        categorization_agent,
    ],
    # Define the workflow for how agents collaborate
    # workflow=[
    #     (extraction_agent, evaluation_agent),
    #     (evaluation_agent, categorization_agent),
    # ]
)

print("Agent definitions loaded.")
