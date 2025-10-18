# Snipperdoodle Agent Service

This directory contains a Python-based microservice that uses the [Agno](https://github.com/agno-agi/agno) framework to power an AI agentic workflow for processing documents and extracting code snippets.

## Setup and Installation

It is recommended to use a virtual environment to manage dependencies for this service.

1.  **Create and activate a virtual environment**:

    ```bash
    # Navigate to the service directory
    cd python-agent-service

    # Create a virtual environment
    python3 -m venv .venv

    # Activate it (on macOS/Linux)
    source .venv/bin/activate
    ```

2.  **Install dependencies**:

    ```bash
    pip install -r requirements.txt
    ```

## Running the Service

This service is built with FastAPI. To run the development server:

```bash
# Make sure your virtual environment is activated
uvicorn main:app --reload --port 8001
```

The service will be available at `http://localhost:8001`.

You can access the auto-generated API documentation at `http://localhost:8001/docs`.

## Architecture

-   `main.py`: The FastAPI application entry point. It exposes the API endpoints that the main Next.js application will call.
-   `requirements.txt`: A list of all Python dependencies.
-   `agents.py` (to be created): Will contain the definitions for the specialized Agno agents.
-   `tools.py` (to be created): Will contain the custom tools used by the agents.
