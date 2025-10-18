#!/bin/bash

# Setup database schema for Snipperdoodle

echo "🔧 Setting up database..."

# Create tables from schema
docker exec snipperdoodle-postgres-1 psql -U snipper -d snipperdoodle <<EOF
-- Create snippets table
CREATE TABLE IF NOT EXISTS snippets (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    content TEXT NOT NULL,
    "fileName" TEXT,
    "fileSize" INTEGER,
    "sqlDialect" TEXT DEFAULT 'SQL Server 2014',
    "analysisStatus" TEXT DEFAULT 'pending',
    purpose TEXT,
    complexity TEXT DEFAULT 'medium',
    "aiAnalysis" JSONB,
    "viewCount" INTEGER DEFAULT 0,
    "lastViewed" TIMESTAMP DEFAULT NOW(),
    "uploadedAt" TIMESTAMP DEFAULT NOW(),
    "updatedAt" TIMESTAMP DEFAULT NOW()
);

-- Create categories table
CREATE TABLE IF NOT EXISTS categories (
    id TEXT PRIMARY KEY,
    name TEXT UNIQUE NOT NULL,
    description TEXT,
    color TEXT DEFAULT '#3B82F6',
    icon TEXT DEFAULT 'code',
    "createdAt" TIMESTAMP DEFAULT NOW(),
    "updatedAt" TIMESTAMP DEFAULT NOW()
);

-- Create tags table
CREATE TABLE IF NOT EXISTS tags (
    id TEXT PRIMARY KEY,
    name TEXT UNIQUE NOT NULL,
    description TEXT,
    color TEXT DEFAULT '#10B981',
    confidence FLOAT,
    "createdAt" TIMESTAMP DEFAULT NOW(),
    "updatedAt" TIMESTAMP DEFAULT NOW()
);

-- Create snippet_categories junction table
CREATE TABLE IF NOT EXISTS snippet_categories (
    "snippetId" TEXT NOT NULL,
    "categoryId" TEXT NOT NULL,
    PRIMARY KEY ("snippetId", "categoryId"),
    FOREIGN KEY ("snippetId") REFERENCES snippets(id) ON DELETE CASCADE,
    FOREIGN KEY ("categoryId") REFERENCES categories(id) ON DELETE CASCADE
);

-- Create snippet_tags junction table
CREATE TABLE IF NOT EXISTS snippet_tags (
    "snippetId" TEXT NOT NULL,
    "tagId" TEXT NOT NULL,
    PRIMARY KEY ("snippetId", "tagId"),
    FOREIGN KEY ("snippetId") REFERENCES snippets(id) ON DELETE CASCADE,
    FOREIGN KEY ("tagId") REFERENCES tags(id) ON DELETE CASCADE
);

-- Create analysis_sessions table
CREATE TABLE IF NOT EXISTS analysis_sessions (
    id TEXT PRIMARY KEY,
    status TEXT DEFAULT 'pending',
    "totalSnippets" INTEGER DEFAULT 0,
    processed INTEGER DEFAULT 0,
    errors INTEGER DEFAULT 0,
    config JSONB,
    "createdAt" TIMESTAMP DEFAULT NOW(),
    "completedAt" TIMESTAMP
);

-- Create configurations table
CREATE TABLE IF NOT EXISTS configurations (
    id TEXT PRIMARY KEY,
    key TEXT UNIQUE NOT NULL,
    value JSONB NOT NULL
);

-- Create knowledge_units table
CREATE TABLE IF NOT EXISTS knowledge_units (
    id TEXT PRIMARY KEY,
    "snippetId" TEXT NOT NULL,
    "kuId" TEXT UNIQUE NOT NULL,
    category TEXT NOT NULL,
    content TEXT NOT NULL,
    evidence JSONB NOT NULL,
    entities JSONB NOT NULL,
    relations JSONB NOT NULL,
    confidence FLOAT DEFAULT 0.0,
    "createdAt" TIMESTAMP DEFAULT NOW(),
    "updatedAt" TIMESTAMP DEFAULT NOW(),
    FOREIGN KEY ("snippetId") REFERENCES snippets(id) ON DELETE CASCADE
);

-- Create dkr_sync_status table
CREATE TABLE IF NOT EXISTS dkr_sync_status (
    id TEXT PRIMARY KEY,
    "snippetId" TEXT UNIQUE NOT NULL,
    status TEXT DEFAULT 'pending',
    "kuCount" INTEGER DEFAULT 0,
    "entityCount" INTEGER DEFAULT 0,
    "relationCount" INTEGER DEFAULT 0,
    "avgConfidence" FLOAT,
    "errorMessage" TEXT,
    "lastSyncedAt" TIMESTAMP,
    "createdAt" TIMESTAMP DEFAULT NOW(),
    "updatedAt" TIMESTAMP DEFAULT NOW(),
    FOREIGN KEY ("snippetId") REFERENCES snippets(id) ON DELETE CASCADE
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_snippets_status ON snippets("analysisStatus");
CREATE INDEX IF NOT EXISTS idx_snippets_uploaded ON snippets("uploadedAt");
CREATE INDEX IF NOT EXISTS idx_knowledge_units_snippet ON knowledge_units("snippetId");
CREATE INDEX IF NOT EXISTS idx_knowledge_units_category ON knowledge_units(category);
CREATE INDEX IF NOT EXISTS idx_knowledge_units_confidence ON knowledge_units(confidence);

EOF

echo "✅ Database schema created!"
echo "📊 Checking tables..."
docker exec snipperdoodle-postgres-1 psql -U snipper -d snipperdoodle -c "\dt"
