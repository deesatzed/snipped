#!/bin/bash

echo "🧪 Testing Upload Functionality (with CSRF token)"
echo "=================================================="
echo ""

# Generate a simple CSRF token (32+ chars)
CSRF_TOKEN=$(openssl rand -hex 32)

# Test 1: Check if server is running
echo "Test 1: Server Health Check"
HEALTH=$(curl -s http://localhost:3000/api/health 2>&1)
if [ $? -eq 0 ]; then
    echo "✅ Server is running"
else
    echo "❌ Server is not responding"
    exit 1
fi
echo ""

# Test 2: Upload with CSRF token
echo "Test 2: Upload sqlSamples.sql"
echo "Using CSRF token: ${CSRF_TOKEN:0:16}..."
echo "Uploading..."

RESPONSE=$(curl -s -X POST http://localhost:3000/api/upload \
    -H "x-csrf-token: $CSRF_TOKEN" \
    -H "origin: http://localhost:3000" \
    -F "file=@sqlSamples.sql" \
    -w "\nHTTP_CODE:%{http_code}")

HTTP_CODE=$(echo "$RESPONSE" | grep "HTTP_CODE" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_CODE")

echo "HTTP Status: $HTTP_CODE"
echo ""
echo "Response:"
echo "$BODY" | jq '.' 2>/dev/null || echo "$BODY"
echo ""

if [ "$HTTP_CODE" = "200" ] || [ "$HTTP_CODE" = "207" ]; then
    echo "✅ Upload succeeded!"
    
    CREATED=$(echo "$BODY" | jq -r '.createdCount' 2>/dev/null)
    TOTAL=$(echo "$BODY" | jq -r '.totalParts' 2>/dev/null)
    
    echo "   📊 Created: $CREATED snippets"
    echo "   📊 Total parts: $TOTAL"
else
    echo "❌ Upload failed with status $HTTP_CODE"
    ERROR=$(echo "$BODY" | jq -r '.error' 2>/dev/null)
    echo "   Error: $ERROR"
fi
echo ""

# Test 3: Check database
echo "Test 3: Verify Database"
sleep 2
SNIPPETS=$(curl -s http://localhost:3000/api/snippets?limit=5)
COUNT=$(echo "$SNIPPETS" | jq -r '.total' 2>/dev/null)

if [ "$COUNT" != "null" ] && [ "$COUNT" != "" ] && [ "$COUNT" -gt 0 ]; then
    echo "✅ Database has $COUNT snippets"
    echo ""
    echo "Sample snippet:"
    echo "$SNIPPETS" | jq '.snippets[0] | {title, content: (.content | .[0:100] + "..."), analysisStatus}' 2>/dev/null
else
    echo "⚠️  Database query returned: $COUNT snippets"
fi
echo ""

# Test 4: Search
echo "Test 4: Search Test"
SEARCH=$(curl -s "http://localhost:3000/api/snippets?searchTerm=SELECT&limit=10")
SEARCH_COUNT=$(echo "$SEARCH" | jq -r '.total' 2>/dev/null)

if [ "$SEARCH_COUNT" != "null" ] && [ "$SEARCH_COUNT" -gt 0 ]; then
    echo "✅ Search found $SEARCH_COUNT results for 'SELECT'"
else
    echo "⚠️  Search found $SEARCH_COUNT results"
fi
echo ""

# Summary
echo "=================================================="
echo "📊 FINAL RESULTS"
echo "=================================================="
if [ "$HTTP_CODE" = "200" ] || [ "$HTTP_CODE" = "207" ]; then
    echo "✅ Upload: SUCCESS ($CREATED snippets created)"
else
    echo "❌ Upload: FAILED"
fi

if [ "$COUNT" -gt 0 ]; then
    echo "✅ Database: $COUNT snippets stored"
else
    echo "❌ Database: Empty or error"
fi

if [ "$SEARCH_COUNT" -gt 0 ]; then
    echo "✅ Search: Working ($SEARCH_COUNT results)"
else
    echo "⚠️  Search: No results"
fi
echo ""
echo "🌐 View in browser: http://localhost:3000/app/library"
echo ""
