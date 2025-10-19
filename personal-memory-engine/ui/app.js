function memoryApp() {
    return {
        // State
        currentView: 'create',
        isLoading: false,
        isSubmitting: false,
        isGeneratingInsights: false,
        successMessage: '',
        errorMessage: '',
        
        // Data
        memories: [],
        insights: [],
        selectedMemory: null,
        
        // Stats
        stats: {
            totalMemories: 0,
            totalPatterns: 0,
            totalInsights: 0,
            pendingAnalysis: 0
        },
        
        // Pagination
        pagination: {
            total: 0,
            limit: 10,
            offset: 0,
            hasMore: false
        },
        
        // Filters
        filters: {
            search: '',
            sourceType: '',
            emotionalTone: '',
            sortBy: 'date'
        },
        
        // New Memory Form
        newMemory: {
            title: '',
            content: '',
            sourceType: 'journal',
            originalDate: new Date().toISOString().slice(0, 16)
        },
        
        // Insights
        insightTimeframe: 'last-month',
        
        // API Base URL
        apiBase: 'http://localhost:3000/api',
        
        // Search debounce timer
        searchTimer: null,
        
        // Initialize
        async init() {
            await this.loadStats();
            await this.loadMemories();
            this.renderViews();
        },
        
        // Render component views
        renderViews() {
            document.getElementById('create-view').innerHTML = createViewTemplate();
            document.getElementById('list-view').innerHTML = listViewTemplate();
            document.getElementById('insights-view').innerHTML = insightsViewTemplate();
            document.getElementById('memory-modal').innerHTML = memoryModalTemplate();
        },
        
        // Load stats
        async loadStats() {
            try {
                const response = await fetch(`${this.apiBase}/memories?limit=1000`);
                const data = await response.json();
                
                this.stats.totalMemories = data.pagination.total;
                this.stats.pendingAnalysis = data.memories.filter(m => m.analysisStatus === 'pending').length;
                
                // Count unique patterns
                const patterns = new Set();
                data.memories.forEach(m => {
                    if (m.patterns) {
                        m.patterns.forEach(p => patterns.add(p.pattern.id));
                    }
                });
                this.stats.totalPatterns = patterns.size;
            } catch (error) {
                console.error('Error loading stats:', error);
            }
        },
        
        // Load memories
        async loadMemories(offset = 0) {
            this.isLoading = true;
            try {
                const params = new URLSearchParams({
                    limit: this.pagination.limit.toString(),
                    offset: offset.toString(),
                    sortBy: this.filters.sortBy,
                    sortOrder: 'desc'
                });
                
                if (this.filters.sourceType) params.append('sourceType', this.filters.sourceType);
                if (this.filters.emotionalTone) params.append('emotionalTone', this.filters.emotionalTone);
                
                const response = await fetch(`${this.apiBase}/memories?${params}`);
                const data = await response.json();
                
                this.memories = data.memories;
                this.pagination = data.pagination;
            } catch (error) {
                console.error('Error loading memories:', error);
                this.showError('Failed to load memories');
            } finally {
                this.isLoading = false;
            }
        },
        
        // Create memory
        async createMemory() {
            this.isSubmitting = true;
            this.clearMessages();
            
            try {
                const response = await fetch(`${this.apiBase}/memories`, {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({
                        title: this.newMemory.title,
                        content: this.newMemory.content,
                        sourceType: this.newMemory.sourceType,
                        originalDate: new Date(this.newMemory.originalDate).toISOString()
                    })
                });
                
                if (!response.ok) throw new Error('Failed to create memory');
                
                const data = await response.json();
                this.showSuccess('Memory created successfully! AI analysis in progress...');
                this.resetForm();
                await this.loadStats();
                
                // Switch to list view after 2 seconds
                setTimeout(() => {
                    this.currentView = 'list';
                    this.loadMemories();
                }, 2000);
            } catch (error) {
                console.error('Error creating memory:', error);
                this.showError('Failed to create memory. Please try again.');
            } finally {
                this.isSubmitting = false;
            }
        },
        
        // Generate insights
        async generateInsights() {
            this.isGeneratingInsights = true;
            try {
                const response = await fetch(`${this.apiBase}/memories/insights?timeframe=${this.insightTimeframe}`);
                const data = await response.json();
                this.insights = data.insights || [];
                this.stats.totalInsights = this.insights.length;
            } catch (error) {
                console.error('Error generating insights:', error);
                this.showError('Failed to generate insights');
            } finally {
                this.isGeneratingInsights = false;
            }
        },
        
        // Select memory for detail view
        selectMemory(memory) {
            this.selectedMemory = memory;
        },
        
        // Reset form
        resetForm() {
            this.newMemory = {
                title: '',
                content: '',
                sourceType: 'journal',
                originalDate: new Date().toISOString().slice(0, 16)
            };
        },
        
        // Debounce search
        debounceSearch() {
            clearTimeout(this.searchTimer);
            this.searchTimer = setTimeout(() => {
                this.loadMemories();
            }, 500);
        },
        
        // Format date
        formatDate(dateString) {
            const date = new Date(dateString);
            return date.toLocaleDateString('en-US', { 
                year: 'numeric', 
                month: 'short', 
                day: 'numeric',
                hour: '2-digit',
                minute: '2-digit'
            });
        },
        
        // Show success message
        showSuccess(message) {
            this.successMessage = message;
            setTimeout(() => this.successMessage = '', 5000);
        },
        
        // Show error message
        showError(message) {
            this.errorMessage = message;
            setTimeout(() => this.errorMessage = '', 5000);
        },
        
        // Clear messages
        clearMessages() {
            this.successMessage = '';
            this.errorMessage = '';
        }
    }
}
