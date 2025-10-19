# Personal Memory Engine - UI

A clean, functional UI built with **Alpine.js** and **Tailwind CSS** for the Personal Memory Engine.

## Features

- ✅ **Create Memory View** - Simple form to add new memories
- ✅ **List Memories View** - Browse, filter, and search memories
- ✅ **Insights View** - Generate and view AI-powered insights
- ✅ **Memory Detail Modal** - View full memory details with analysis
- ✅ **Real-time Stats** - Dashboard showing totals and analysis status
- ✅ **Responsive Design** - Works on desktop and mobile

## Tech Stack

- **Alpine.js 3.x** - Lightweight reactive framework
- **Tailwind CSS** - Utility-first CSS framework
- **Font Awesome 6** - Icons
- **Vanilla JavaScript** - No build step required

## Setup

### 1. Start the API Server

```bash
# From the main app directory
cd /Volumes/WS4TB/snipperdoodle/app
npm run dev
```

The API will be available at `http://localhost:3000/api`

### 2. Serve the UI

You can use any static file server. Here are a few options:

**Option A: Python (if installed)**
```bash
cd /Volumes/WS4TB/snipperdoodle/personal-memory-engine/ui
python3 -m http.server 8080
```

**Option B: Node.js http-server**
```bash
npx http-server -p 8080
```

**Option C: VS Code Live Server**
- Install the "Live Server" extension
- Right-click `index.html` and select "Open with Live Server"

### 3. Open in Browser

Navigate to `http://localhost:8080` (or whatever port your server uses)

## File Structure

```
ui/
├── index.html              # Main HTML file
├── styles.css              # Custom styles
├── app.js                  # Alpine.js app logic
├── components/
│   ├── create-view.js      # Create memory form
│   ├── list-view.js        # Memory list with filters
│   ├── insights-view.js    # Insights generation
│   └── memory-modal.js     # Memory detail modal
└── README.md               # This file
```

## Configuration

To change the API endpoint, edit `app.js`:

```javascript
// Default
apiBase: 'http://localhost:3000/api',

// For production
apiBase: 'https://your-domain.com/api',
```

## Usage

### Creating a Memory

1. Click "New Memory" button
2. Fill in title, content, source type, and date
3. Click "Create Memory"
4. AI analysis will start automatically (takes ~10-15 seconds)

### Viewing Memories

1. Click "All Memories" button
2. Use filters to narrow down results:
   - Search by text
   - Filter by source type
   - Filter by emotional tone
   - Sort by date, significance, or complexity
3. Click any memory card to view full details

### Generating Insights

1. Click "Insights" button
2. Select a timeframe (last week, month, quarter, year, or all time)
3. Click "Generate Insights"
4. AI will analyze patterns and generate actionable insights

## Features Explained

### Stats Dashboard
- **Total Memories**: Count of all memories created
- **Patterns Found**: Unique patterns identified across memories
- **Insights Generated**: Number of AI-generated insights
- **Analysis Status**: How many memories are pending analysis

### Memory Cards
Each memory card shows:
- Title and date
- Source type (journal, note, etc.)
- Analysis status (completed/pending)
- Complexity and significance scores
- Core insight (if analyzed)
- Tags (emotional, cognitive, behavioral, etc.)

### Memory Detail Modal
Click any memory to see:
- Full content
- Core insight and extracted pattern
- Emotional tone and cognitive type
- Complexity and significance scores
- All tags with categories
- Related patterns with frequency

### Insights
AI-generated insights include:
- **Trend**: Pattern frequency changes over time
- **Connection**: Relationships between patterns
- **Behavioral**: Recurring behavior cycles
- **Emotional**: Emotional pattern recognition
- **Warning**: Negative patterns intensifying
- **Celebration**: Positive changes achieved
- **Recommendation**: Suggested actions

## Troubleshooting

### API Connection Issues

If you see "Failed to load memories" errors:

1. Check that the API server is running (`npm run dev` in `/app`)
2. Verify the API is accessible at `http://localhost:3000/api/memories`
3. Check browser console for CORS errors
4. Ensure `apiBase` in `app.js` matches your API URL

### Analysis Not Completing

If memories stay in "pending" status:

1. Check that `OPENAI_API_KEY` is set in `.env`
2. Verify GPT-5 access with your OpenAI account
3. Check API server logs for errors
4. Manually trigger analysis: `curl -X POST http://localhost:3000/api/memories/analyze`

### UI Not Loading

1. Ensure all files are in the correct directory structure
2. Check browser console for JavaScript errors
3. Verify CDN links are accessible (Alpine.js, Tailwind, Font Awesome)
4. Try hard refresh (Cmd+Shift+R on Mac, Ctrl+Shift+R on Windows)

## Next Steps

- [ ] Add authentication (NextAuth)
- [ ] Implement pattern network visualization
- [ ] Add export functionality (PDF, Markdown)
- [ ] Create mobile app version
- [ ] Add voice input for memories
- [ ] Implement real-time collaboration

## Contributing

This UI is designed to be simple and extensible. To add new features:

1. Create a new component in `components/`
2. Add the template function
3. Import in `index.html`
4. Add logic to `app.js`

## License

MIT
