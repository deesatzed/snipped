#!/bin/bash

echo "🧪 Testing Upload Functionality"
echo "================================"
echo ""

# Test 1: Check if server is running
echo "Test 1: Server Health Check"
HEALTH=$(curl -s http://localhost:3000/api/health 2>&1)
if [ $? -eq 0 ]; then
    echo "✅ Server is running"
else
    echo "❌ Server is not responding"
    echo "   Make sure 'yarn dev' is running in app/"
    exit 1
fi
echo ""

# Test 2: Check if sqlSamples.sql exists
echo "Test 2: Check Sample File"
if [ -f "sqlSamples.sql" ]; then
    SIZE=$(wc -c < sqlSamples.sql)
    echo "✅ sqlSamples.sql found (${SIZE} bytes)"
else
    echo "❌ sqlSamples.sql not found"
    exit 1
fi
echo ""

# Test 3: Upload the file
echo "Test 3: Upload sqlSamples.sql"
echo "Uploading..."
RESPONSE=$(curl -s -X POST http://localhost:3000/api/upload \
    -F "file=@sqlSamples.sql" \
    -w "\nHTTP_CODE:%{http_code}")

HTTP_CODE=$(echo "$RESPONSE" | grep "HTTP_CODE" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_CODE")

echo "HTTP Status: $HTTP_CODE"
echo "Response:"
echo "$BODY" | jq '.' 2>/dev/null || echo "$BODY"
echo ""

if [ "$HTTP_CODE" = "200" ] || [ "$HTTP_CODE" = "207" ]; then
    echo "✅ Upload succeeded"
    
    # Extract snippet count
    CREATED=$(echo "$BODY" | jq -r '.createdCount' 2>/dev/null)
    TOTAL=$(echo "$BODY" | jq -r '.totalParts' 2>/dev/null)
    
    if [ "$CREATED" != "null" ] && [ "$CREATED" != "" ]; then
        echo "   Created: $CREATED snippets"
        echo "   Total parts: $TOTAL"
    fi
else
    echo "❌ Upload failed"
    exit 1
fi
echo ""

# Test 4: Verify snippets in database
echo "Test 4: Verify Snippets in Database"
sleep 2  # Give it a moment to process
SNIPPETS=$(curl -s http://localhost:3000/api/snippets?limit=5)
COUNT=$(echo "$SNIPPETS" | jq -r '.total' 2>/dev/null)

if [ "$COUNT" != "null" ] && [ "$COUNT" != "" ] && [ "$COUNT" -gt 0 ]; then
    echo "✅ Found $COUNT snippets in database"
    echo ""
    echo "Sample snippet:"
    echo "$SNIPPETS" | jq '.snippets[0] | {title, analysisStatus, complexity}' 2>/dev/null
else
    echo "⚠️  No snippets found in database (count: $COUNT)"
    echo "   This might mean the database isn't properly configured"
fi
echo ""

# Test 5: Test search
echo "Test 5: Test Search Functionality"
SEARCH_RESULT=$(curl -s "http://localhost:3000/api/snippets?searchTerm=SELECT")
SEARCH_COUNT=$(echo "$SEARCH_RESULT" | jq -r '.total' 2>/dev/null)

if [ "$SEARCH_COUNT" != "null" ] && [ "$SEARCH_COUNT" != "" ]; then
    echo "✅ Search works - found $SEARCH_COUNT results for 'SELECT'"
else
    echo "⚠️  Search returned no results"
fi
echo ""

# Summary
echo "================================"
echo "📊 TEST SUMMARY"
echo "================================"
echo "✅ Server: Running"
echo "✅ Upload: Working"
if [ "$COUNT" -gt 0 ]; then
    echo "✅ Database: $COUNT snippets"
else
    echo "⚠️  Database: No snippets (may need schema setup)"
fi
if [ "$SEARCH_COUNT" -gt 0 ]; then
    echo "✅ Search: $SEARCH_COUNT results"
else
    echo "⚠️  Search: No results"
fi
echo ""
echo "🌐 Open http://localhost:3000/app/library to view snippets"
echo ""
