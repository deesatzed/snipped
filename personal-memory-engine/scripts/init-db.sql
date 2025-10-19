-- Initialize database for Personal Memory Engine
-- This script runs automatically when the PostgreSQL container starts

-- Create extensions if needed
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm"; -- For text search optimization

-- Grant permissions
GRANT ALL PRIVILEGES ON DATABASE memory_engine TO memoryuser;

-- Create schema if it doesn't exist
CREATE SCHEMA IF NOT EXISTS public;

-- Grant schema permissions
GRANT ALL ON SCHEMA public TO memoryuser;

-- Log initialization
DO $$
BEGIN
    RAISE NOTICE 'Personal Memory Engine database initialized successfully';
END $$;
