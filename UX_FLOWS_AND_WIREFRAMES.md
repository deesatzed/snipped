# UX Flows & Wireframes - Snipperdoodle

## 📱 Current User Interface

### Home Page Layout

```
╔═══════════════════════════════════════════════════════════════╗
║  🍪 Snipperdoodle                                             ║
║  Healthcare EHR T-SQL Snippet Librarian                       ║
║                                        [Upload] [Search]      ║
╚═══════════════════════════════════════════════════════════════╝
║                                                               ║
║  ┌─────────────────────────────────────────────────────────┐ ║
║  │ Upload SQL Files                                        │ ║
║  │ Upload your T-SQL files to automatically extract and    │ ║
║  │ categorize snippets.                                    │ ║
║  │                                                         │ ║
║  │ ┌─────────────────────────────────────────────────────┐│ ║
║  │ │                                                     ││ ║
║  │ │              📁 Drag files here or click            ││ ║
║  │ │                 to select                           ││ ║
║  │ │                                                     ││ ║
║  │ │  Supported: .sql, .txt, .py, .js                   ││ ║
║  │ │                                                     ││ ║
║  │ └─────────────────────────────────────────────────────┘│ ║
║  │                                                         │ ║
║  │ [Browse Files]                                          │ ║
║  │                                                         │ ║
║  └─────────────────────────────────────────────────────────┘ ║
║                                                               ║
╚═══════════════════════════════════════════════════════════════╝
```

### Upload State (Hover)

```
╔═══════════════════════════════════════════════════════════════╗
║  🍪 Snipperdoodle                                             ║
╚═══════════════════════════════════════════════════════════════╝
║                                                               ║
║  ┌─────────────────────────────────────────────────────────┐ ║
║  │ Upload SQL Files                                        │ ║
║  │                                                         │ ║
║  │ ┌─────────────────────────────────────────────────────┐│ ║
║  │ │ 🔵 DRAG OVER - Ready to drop files                 ││ ║
║  │ │                                                     ││ ║
║  │ │              📁 Drop your files here                ││ ║
║  │ │                                                     ││ ║
║  │ └─────────────────────────────────────────────────────┘│ ║
║  │ (Blue background, blue border)                         │ ║
║  │                                                         │ ║
║  └─────────────────────────────────────────────────────────┘ ║
║                                                               ║
╚═══════════════════════════════════════════════════════════════╝
```

---

## 🔄 User Flows

### Flow 1: Upload & Process

```
START
  │
  ├─→ User lands on home page
  │   └─→ Sees upload section
  │
  ├─→ User drags SQL file
  │   └─→ Visual feedback (blue highlight)
  │
  ├─→ User drops file
  │   └─→ File selected
  │   └─→ [TODO] Upload to server
  │
  ├─→ Server processes file
  │   └─→ [TODO] Extract snippets
  │   └─→ [TODO] Validate syntax
  │   └─→ [TODO] Repair issues
  │   └─→ [TODO] Categorize
  │
  ├─→ Results returned
  │   └─→ [TODO] Display in library
  │   └─→ [TODO] Show statistics
  │
  └─→ END
```

**Current Status**: ⚠️ Steps 3-6 not implemented

---

### Flow 2: Search Snippets

```
START
  │
  ├─→ User clicks [Search] tab
  │   └─→ [TODO] Search interface loads
  │
  ├─→ User enters search term
  │   └─→ [TODO] Real-time suggestions
  │
  ├─→ User submits search
  │   └─→ [TODO] API call to /api/snippets/search
  │
  ├─→ Results displayed
  │   └─→ [TODO] Snippet cards
  │   └─→ [TODO] Pagination
  │
  ├─→ User clicks snippet
  │   └─→ [TODO] Details modal opens
  │   └─→ [TODO] Full code displayed
  │   └─→ [TODO] Copy button
  │
  └─→ END
```

**Current Status**: ❌ Not implemented

---

### Flow 3: Browse Library

```
START
  │
  ├─→ User navigates to /library
  │   └─→ Library page loads
  │   └─→ [TODO] Fetch snippets from DB
  │
  ├─→ Snippets displayed in grid
  │   └─→ [TODO] Snippet cards
  │   └─→ [TODO] Category badges
  │   └─→ [TODO] Status indicators
  │
  ├─→ User filters by category
  │   └─→ [TODO] Category dropdown
  │   └─→ [TODO] Results updated
  │
  ├─→ User sorts results
  │   └─→ [TODO] Sort options
  │   └─→ [TODO] Results re-ordered
  │
  ├─→ User clicks snippet
  │   └─→ [TODO] Details view opens
  │   └─→ [TODO] Full code shown
  │   └─→ [TODO] Metadata displayed
  │
  └─→ END
```

**Current Status**: ⚠️ Placeholder only

---

## 📐 Wireframes

### Wireframe 1: Home Page (Current)

```
┌──────────────────────────────────────────────────────────────┐
│ Header: Logo + Title + Nav Tabs                              │
├──────────────────────────────────────────────────────────────┤
│                                                              │
│  Upload Section (Active Tab)                                │
│  ┌────────────────────────────────────────────────────────┐ │
│  │ Title: Upload SQL Files                                │ │
│  │ Description: Upload your T-SQL files...                │ │
│  │                                                        │ │
│  │ ┌──────────────────────────────────────────────────┐  │ │
│  │ │ Drag & Drop Zone                                 │  │ │
│  │ │ - Icon                                           │  │ │
│  │ │ - Main text                                      │  │ │
│  │ │ - Supported formats                              │  │ │
│  │ │ - Browse button                                  │  │ │
│  │ └──────────────────────────────────────────────────┘  │ │
│  │                                                        │ │
│  └────────────────────────────────────────────────────────┘ │
│                                                              │
└──────────────────────────────────────────────────────────────┘
```

### Wireframe 2: Library Page (Current)

```
┌──────────────────────────────────────────────────────────────┐
│ Header: Logo + Title + Nav                                   │
├──────────────────────────────────────────────────────────────┤
│                                                              │
│ Title: Snippet Library                                       │
│ Description: Browse, search, and manage...                   │
│                                                              │
│ Search: [________________]  [Filter ▼]  [Sort ▼]           │
│                                                              │
│ ┌────────────────────────────────────────────────────────┐ │
│ │ Snippet Card                                           │ │
│ │ Code preview...                                        │ │
│ │ Category: [Reporting]  Status: [Valid]  Conf: 0.97   │ │
│ └────────────────────────────────────────────────────────┘ │
│                                                              │
│ ┌────────────────────────────────────────────────────────┐ │
│ │ Snippet Card                                           │ │
│ │ Code preview...                                        │ │
│ │ Category: [Data-Staging]  Status: [Partial]  Conf: 0.8 │
│ └────────────────────────────────────────────────────────┘ │
│                                                              │
│ [< Previous]  Page 1 of 5  [Next >]                        │
│                                                              │
└──────────────────────────────────────────────────────────────┘
```

### Wireframe 3: Snippet Details Modal

```
┌──────────────────────────────────────────────────────────────┐
│ ✕ Snippet Details                                            │
├──────────────────────────────────────────────────────────────┤
│                                                              │
│ Category: [Reporting]  Status: [Valid]  Confidence: 0.97   │
│ Source: sqlSamples.sql                                       │
│ Tags: [select] [join] [reporting]                           │
│                                                              │
│ Explanation:                                                 │
│ Data retrieval query with multiple joins                     │
│                                                              │
│ Code:                                                        │
│ ┌────────────────────────────────────────────────────────┐ │
│ │ SELECT col1, col2, col3                               │ │
│ │ FROM table1                                            │ │
│ │ JOIN table2 ON table1.id = table2.id                  │ │
│ │ WHERE col1 = 'value'                                  │ │
│ │ ORDER BY col1                                          │ │
│ └────────────────────────────────────────────────────────┘ │
│                                                              │
│ [Copy Code]  [Export]  [Share]  [Close]                    │
│                                                              │
└──────────────────────────────────────────────────────────────┘
```

---

## 🎨 Component States

### Button States

```
Default:
┌──────────────┐
│ Upload       │
└──────────────┘

Hover:
┌──────────────┐
│ Upload       │  (darker background)
└──────────────┘

Active:
┌──────────────┐
│ Upload       │  (blue background, white text)
└──────────────┘

Disabled:
┌──────────────┐
│ Upload       │  (gray, no hover)
└──────────────┘
```

### Input States

```
Default:
┌─────────────────────────┐
│ Search snippets...      │
└─────────────────────────┘

Focus:
┌─────────────────────────┐
│ Search snippets...      │  (blue border)
└─────────────────────────┘

Filled:
┌─────────────────────────┐
│ SELECT * FROM           │  (text visible)
└─────────────────────────┘

Error:
┌─────────────────────────┐
│ [error text]            │  (red border)
└─────────────────────────┘
```

### Card States

```
Default:
┌─────────────────────────┐
│ Snippet Card            │
│ Code preview...         │
│ Category | Status       │
└─────────────────────────┘

Hover:
┌─────────────────────────┐
│ Snippet Card            │  (shadow, slight lift)
│ Code preview...         │
│ Category | Status       │
└─────────────────────────┘

Selected:
┌─────────────────────────┐
│ Snippet Card            │  (blue border)
│ Code preview...         │
│ Category | Status       │
└─────────────────────────┘
```

---

## 🔄 Navigation Structure

### Current Navigation

```
Home (/)
  ├─ Upload Tab
  └─ Search Tab

Library (/library)
  └─ Snippet Grid

Upload (/upload)
  └─ Upload Interface

Categories (/categories)
  └─ Category View

Analytics (/analytics)
  └─ Analytics Dashboard

Settings (/settings)
  └─ Settings Panel

Community (/community)
  └─ Community Hub

Normalize (/normalize)
  └─ Normalization Tools
```

**Issue**: ⚠️ No main menu to access these pages

---

## 📊 Data Display Patterns

### Snippet Card

```
┌────────────────────────────────────────────┐
│ SELECT col1, col2 FROM table WHERE...      │  (code preview)
│                                            │
│ [Reporting] [Valid] 0.97                   │  (metadata)
│                                            │
│ [Copy]  [Details]  [Export]                │  (actions)
└────────────────────────────────────────────┘
```

### Snippet List

```
┌────────────────────────────────────────────┐
│ Snippet 1 - SELECT * FROM users            │
│ Category: Reporting | Status: Valid        │
├────────────────────────────────────────────┤
│ Snippet 2 - INSERT INTO logs VALUES        │
│ Category: Data-Manipulation | Status: Valid│
├────────────────────────────────────────────┤
│ Snippet 3 - WITH cte AS (SELECT...)        │
│ Category: CTE | Status: Partial            │
└────────────────────────────────────────────┘
```

### Filter Panel

```
┌─────────────────────────────────────────┐
│ Filters                                 │
├─────────────────────────────────────────┤
│ Category:                               │
│ ☐ Reporting (119)                       │
│ ☐ Data-Staging (59)                     │
│ ☐ General (1)                           │
│                                         │
│ Status:                                 │
│ ☐ Valid (151)                           │
│ ☐ Partial (7)                           │
│ ☐ Invalid (28)                          │
│                                         │
│ Confidence:                             │
│ ☐ 1.0 (144)                             │
│ ☐ 0.9 (28)                              │
│ ☐ 0.8 (7)                               │
│                                         │
│ [Apply Filters]  [Reset]                │
└─────────────────────────────────────────┘
```

---

## 🎯 Interaction Patterns

### Drag & Drop Upload

```
1. User drags file over drop zone
   └─ Border changes to blue
   └─ Background becomes light blue
   └─ Text changes to "Drop here"

2. User drops file
   └─ File is processed
   └─ Loading spinner appears
   └─ Progress bar shows

3. Upload completes
   └─ Success message appears
   └─ Results displayed
   └─ Spinner disappears
```

### Search with Results

```
1. User types in search box
   └─ Real-time suggestions appear
   └─ Matching snippets highlighted

2. User presses Enter or clicks Search
   └─ Loading state shown
   └─ Results fetched from API

3. Results displayed
   └─ Snippet cards shown
   └─ Pagination controls visible
   └─ Result count displayed
```

### Filter & Sort

```
1. User clicks Filter button
   └─ Filter panel opens
   └─ Options displayed

2. User selects filters
   └─ Checkboxes marked
   └─ Count updates

3. User clicks Apply
   └─ Results filtered
   └─ Count updated
   └─ Panel closes
```

---

## 📱 Responsive Breakpoints

### Mobile (< 640px)

```
┌──────────────────────┐
│ 🍪 Snipperdoodle     │
│ ☰ Menu               │
├──────────────────────┤
│                      │
│ Upload Section       │
│ ┌──────────────────┐ │
│ │ Drag & Drop Zone │ │
│ └──────────────────┘ │
│                      │
│ [Browse Files]       │
│                      │
└──────────────────────┘
```

### Tablet (640px - 1024px)

```
┌────────────────────────────────────────┐
│ 🍪 Snipperdoodle                       │
│ [Upload] [Search] [Library]            │
├────────────────────────────────────────┤
│                                        │
│ Upload Section                         │
│ ┌──────────────────────────────────┐  │
│ │ Drag & Drop Zone                 │  │
│ └──────────────────────────────────┘  │
│                                        │
│ [Browse Files]                         │
│                                        │
└────────────────────────────────────────┘
```

### Desktop (> 1024px)

```
┌──────────────────────────────────────────────────────────┐
│ 🍪 Snipperdoodle                                         │
│ [Upload] [Search] [Library] [Categories] [Analytics]    │
├──────────────────────────────────────────────────────────┤
│                                                          │
│ Upload Section                                           │
│ ┌────────────────────────────────────────────────────┐  │
│ │ Drag & Drop Zone                                   │  │
│ └────────────────────────────────────────────────────┘  │
│                                                          │
│ [Browse Files]                                           │
│                                                          │
└──────────────────────────────────────────────────────────┘
```

---

## 🎨 Color Usage

### Primary Actions
- **Upload Button**: Blue (#3B82F6)
- **Search Button**: Blue (#3B82F6)
- **Active Tab**: Blue background

### Status Indicators
- **Valid**: Green (#10B981)
- **Partial**: Yellow (#F59E0B)
- **Invalid**: Red (#EF4444)

### Hover States
- **Buttons**: Darker shade
- **Cards**: Shadow + lift
- **Inputs**: Blue border

### Feedback
- **Success**: Green toast
- **Error**: Red toast
- **Info**: Blue toast
- **Warning**: Yellow toast

---

## 🚀 Recommended Enhancements

### Phase 1: Core Functionality
1. Connect upload to backend
2. Implement search
3. Display real snippets
4. Add error handling

### Phase 2: Navigation
1. Add main menu
2. Add breadcrumbs
3. Add page links
4. Add footer

### Phase 3: User Feedback
1. Add loading states
2. Add success/error messages
3. Add progress indicators
4. Add notifications

### Phase 4: Advanced
1. Add filtering
2. Add sorting
3. Add pagination
4. Add export options

---

**Last Updated**: 2025-10-17  
**Status**: Analysis Complete  
**Version**: 1.0
