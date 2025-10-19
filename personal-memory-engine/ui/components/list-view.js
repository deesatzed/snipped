function listViewTemplate() {
    return `
        <div class="fade-in">
            <!-- Filters -->
            <div class="bg-white rounded-lg shadow-sm p-4 mb-6">
                <div class="grid grid-cols-4 gap-4">
                    <div>
                        <label class="block text-sm font-medium text-gray-700 mb-2">Search</label>
                        <input type="text" 
                               x-model="filters.search" 
                               @input="debounceSearch()"
                               placeholder="Search memories..."
                               class="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-purple-500">
                    </div>
                    <div>
                        <label class="block text-sm font-medium text-gray-700 mb-2">Source Type</label>
                        <select x-model="filters.sourceType" 
                                @change="loadMemories()"
                                class="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-purple-500">
                            <option value="">All Types</option>
                            <option value="journal">Journal</option>
                            <option value="note">Note</option>
                            <option value="transcript">Transcript</option>
                            <option value="voice-memo">Voice Memo</option>
                            <option value="meeting-notes">Meeting Notes</option>
                        </select>
                    </div>
                    <div>
                        <label class="block text-sm font-medium text-gray-700 mb-2">Emotional Tone</label>
                        <select x-model="filters.emotionalTone" 
                                @change="loadMemories()"
                                class="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-purple-500">
                            <option value="">All Emotions</option>
                            <option value="anxiety">Anxiety</option>
                            <option value="joy">Joy</option>
                            <option value="frustration">Frustration</option>
                            <option value="clarity">Clarity</option>
                            <option value="neutral">Neutral</option>
                        </select>
                    </div>
                    <div>
                        <label class="block text-sm font-medium text-gray-700 mb-2">Sort By</label>
                        <select x-model="filters.sortBy" 
                                @change="loadMemories()"
                                class="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-purple-500">
                            <option value="date">Date (Newest)</option>
                            <option value="significance">Significance</option>
                            <option value="complexity">Complexity</option>
                        </select>
                    </div>
                </div>
            </div>

            <!-- Loading State -->
            <div x-show="isLoading" class="text-center py-12">
                <i class="fas fa-spinner fa-spin text-4xl text-purple-600"></i>
                <p class="text-gray-600 mt-4">Loading memories...</p>
            </div>

            <!-- Memories List -->
            <div x-show="!isLoading" class="space-y-4">
                <template x-for="memory in memories" :key="memory.id">
                    <div class="bg-white rounded-lg shadow-sm p-6 hover:shadow-md transition cursor-pointer"
                         @click="selectMemory(memory)">
                        <div class="flex items-start justify-between mb-3">
                            <div class="flex-1">
                                <h3 class="text-lg font-semibold text-gray-900" x-text="memory.title"></h3>
                                <div class="flex items-center gap-4 text-sm text-gray-600 mt-1">
                                    <span><i class="far fa-calendar mr-1"></i><span x-text="formatDate(memory.originalDate)"></span></span>
                                    <span><i class="far fa-file mr-1"></i><span x-text="memory.sourceType"></span></span>
                                    <span x-show="memory.analysisStatus === 'completed'" class="text-green-600">
                                        <i class="fas fa-check-circle mr-1"></i>Analyzed
                                    </span>
                                    <span x-show="memory.analysisStatus === 'pending'" class="text-orange-600">
                                        <i class="fas fa-clock mr-1"></i>Analyzing...
                                    </span>
                                </div>
                            </div>
                            <div class="flex gap-2">
                                <span x-show="memory.complexityScore" 
                                      class="px-3 py-1 bg-blue-100 text-blue-800 rounded-full text-xs font-semibold">
                                    Complexity: <span x-text="(memory.complexityScore * 100).toFixed(0) + '%'"></span>
                                </span>
                                <span x-show="memory.significanceScore" 
                                      class="px-3 py-1 bg-purple-100 text-purple-800 rounded-full text-xs font-semibold">
                                    Significance: <span x-text="(memory.significanceScore * 100).toFixed(0) + '%'"></span>
                                </span>
                            </div>
                        </div>

                        <p class="text-gray-700 mb-3 line-clamp-2" x-text="memory.content.substring(0, 200) + '...'"></p>

                        <div x-show="memory.coreInsight" class="mb-3 p-3 bg-purple-50 rounded-lg border border-purple-100">
                            <div class="text-xs font-semibold text-purple-700 mb-1">Core Insight</div>
                            <div class="text-sm text-purple-900" x-text="memory.coreInsight"></div>
                        </div>

                        <div x-show="memory.tags && memory.tags.length > 0" class="flex flex-wrap gap-2">
                            <template x-for="tag in memory.tags" :key="tag.tag.id">
                                <span class="px-2 py-1 bg-gray-100 text-gray-700 rounded text-xs"
                                      x-text="tag.tag.name"></span>
                            </template>
                        </div>
                    </div>
                </template>

                <!-- Empty State -->
                <div x-show="memories.length === 0 && !isLoading" class="text-center py-12">
                    <i class="fas fa-inbox text-6xl text-gray-300 mb-4"></i>
                    <p class="text-gray-600 text-lg">No memories found</p>
                    <button @click="currentView = 'create'" 
                            class="mt-4 px-6 py-2 bg-purple-600 text-white rounded-lg hover:bg-purple-700">
                        Create Your First Memory
                    </button>
                </div>
            </div>

            <!-- Pagination -->
            <div x-show="pagination.total > pagination.limit" class="mt-6 flex justify-center gap-2">
                <button @click="loadMemories(pagination.offset - pagination.limit)" 
                        :disabled="pagination.offset === 0"
                        class="px-4 py-2 border border-gray-300 rounded-lg hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed">
                    Previous
                </button>
                <span class="px-4 py-2 text-gray-700">
                    Page <span x-text="Math.floor(pagination.offset / pagination.limit) + 1"></span> of 
                    <span x-text="Math.ceil(pagination.total / pagination.limit)"></span>
                </span>
                <button @click="loadMemories(pagination.offset + pagination.limit)" 
                        :disabled="!pagination.hasMore"
                        class="px-4 py-2 border border-gray-300 rounded-lg hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed">
                    Next
                </button>
            </div>
        </div>
    `;
}
