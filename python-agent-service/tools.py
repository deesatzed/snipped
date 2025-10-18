from agno.tools import BaseTool

# This file will contain the custom tools that our Agno agents will use.

class FileReaderTool(BaseTool):
    """A tool to read the content of a file given a path."""

    def run(self, file_path: str) -> str:
        """Reads and returns the content of the specified file."""
        print(f"[FileReaderTool] Reading file: {file_path}")
        try:
            with open(file_path, 'r', encoding='utf-8') as f:
                content = f.read()
            return content
        except Exception as e:
            return f"Error reading file: {e}"

class CodeSyntaxCheckerTool(BaseTool):
    """A tool to check the syntax of a code snippet."""

    def run(self, code: str, language: str) -> dict:
        """Checks the syntax of the code. Returns a dictionary with validity and an error message if applicable."""
        print(f"[CodeSyntaxCheckerTool] Checking {language} code snippet.")
        # TODO: Implement actual syntax checking logic, e.g., using libraries like 'py_compile' for Python
        # or by calling a language server.
        is_valid = True # Placeholder
        error = None # Placeholder
        return {"is_valid": is_valid, "error": error}

class CategoriesKnowledgeBase:
    """A knowledge source providing the available snippet categories."""

    def get_categories(self) -> list[str]:
        """Returns a list of predefined categories."""
        print("[CategoriesKnowledgeBase] Fetching categories.")
        return [
            "database",
            "api-client",
            "authentication",
            "file-io",
            "ui-component",
            "utility-script",
            "testing",
        ]

print("Tool definitions loaded.")
