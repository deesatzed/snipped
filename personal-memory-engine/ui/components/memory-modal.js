function memoryModalTemplate() {
    return `
        <div @click.self="selectedMemory = null"
             class="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center p-4 z-50">
            <div class="bg-white rounded-lg shadow-xl max-w-3xl w-full max-h-[90vh] overflow-y-auto p-6"
                 @click.stop>
                <div class="flex items-start justify-between mb-4">
                    <h2 class="text-2xl font-bold text-gray-900" x-text="selectedMemory?.title"></h2>
                    <button @click="selectedMemory = null" class="text-gray-500 hover:text-gray-700">
                        <i class="fas fa-times text-xl"></i>
                    </button>
                </div>

                <div class="space-y-4">
                    <!-- Metadata -->
                    <div class="flex items-center gap-4 text-sm text-gray-600 pb-4 border-b">
                        <span><i class="far fa-calendar mr-1"></i><span x-text="formatDate(selectedMemory?.originalDate)"></span></span>
                        <span><i class="far fa-file mr-1"></i><span x-text="selectedMemory?.sourceType"></span></span>
                        <span x-show="selectedMemory?.analysisStatus === 'completed'" class="text-green-600">
                            <i class="fas fa-check-circle mr-1"></i>Analyzed
                        </span>
                    </div>

                    <!-- Content -->
                    <div>
                        <div class="text-sm font-medium text-gray-700 mb-2">Content</div>
                        <div class="text-gray-800 whitespace-pre-wrap bg-gray-50 p-4 rounded-lg" x-text="selectedMemory?.content"></div>
                    </div>

                    <!-- Core Insight -->
                    <div x-show="selectedMemory?.coreInsight" class="p-4 bg-purple-50 rounded-lg border border-purple-200">
                        <div class="text-sm font-semibold text-purple-700 mb-2">
                            <i class="fas fa-lightbulb mr-2"></i>Core Insight
                        </div>
                        <div class="text-purple-900" x-text="selectedMemory?.coreInsight"></div>
                    </div>

                    <!-- Extracted Pattern -->
                    <div x-show="selectedMemory?.extractedPattern" class="p-4 bg-blue-50 rounded-lg border border-blue-200">
                        <div class="text-sm font-semibold text-blue-700 mb-2">
                            <i class="fas fa-project-diagram mr-2"></i>Extracted Pattern
                        </div>
                        <div class="text-blue-900" x-text="selectedMemory?.extractedPattern"></div>
                    </div>

                    <!-- Analysis Scores -->
                    <div class="grid grid-cols-2 gap-4">
                        <div class="p-3 bg-gray-50 rounded-lg">
                            <div class="text-xs text-gray-600 mb-1">Emotional Tone</div>
                            <div class="font-semibold text-gray-900" x-text="selectedMemory?.emotionalTone || 'N/A'"></div>
                        </div>
                        <div class="p-3 bg-gray-50 rounded-lg">
                            <div class="text-xs text-gray-600 mb-1">Cognitive Type</div>
                            <div class="font-semibold text-gray-900" x-text="selectedMemory?.cognitiveType || 'N/A'"></div>
                        </div>
                        <div class="p-3 bg-blue-50 rounded-lg">
                            <div class="text-xs text-blue-700 mb-1">Complexity Score</div>
                            <div class="font-semibold text-blue-900" x-text="selectedMemory?.complexityScore ? (selectedMemory.complexityScore * 100).toFixed(0) + '%' : 'N/A'"></div>
                        </div>
                        <div class="p-3 bg-purple-50 rounded-lg">
                            <div class="text-xs text-purple-700 mb-1">Significance Score</div>
                            <div class="font-semibold text-purple-900" x-text="selectedMemory?.significanceScore ? (selectedMemory.significanceScore * 100).toFixed(0) + '%' : 'N/A'"></div>
                        </div>
                    </div>

                    <!-- Tags -->
                    <div x-show="selectedMemory?.tags && selectedMemory.tags.length > 0">
                        <div class="text-sm font-medium text-gray-700 mb-2">
                            <i class="fas fa-tags mr-2"></i>Tags
                        </div>
                        <div class="flex flex-wrap gap-2">
                            <template x-for="tag in selectedMemory?.tags" :key="tag.tag.id">
                                <span class="px-3 py-1 rounded-full text-sm"
                                      :class="{
                                          'bg-red-100 text-red-800': tag.tag.category === 'emotional',
                                          'bg-blue-100 text-blue-800': tag.tag.category === 'cognitive',
                                          'bg-green-100 text-green-800': tag.tag.category === 'behavioral',
                                          'bg-yellow-100 text-yellow-800': tag.tag.category === 'temporal',
                                          'bg-purple-100 text-purple-800': tag.tag.category === 'contextual'
                                      }">
                                    <span x-text="tag.tag.name"></span>
                                    <span class="text-xs opacity-75" x-text="' (' + tag.tag.category + ')'"></span>
                                </span>
                            </template>
                        </div>
                    </div>

                    <!-- Related Patterns -->
                    <div x-show="selectedMemory?.patterns && selectedMemory.patterns.length > 0">
                        <div class="text-sm font-medium text-gray-700 mb-2">
                            <i class="fas fa-network-wired mr-2"></i>Related Patterns
                        </div>
                        <div class="space-y-2">
                            <template x-for="pattern in selectedMemory?.patterns" :key="pattern.pattern.id">
                                <div class="p-3 bg-gray-50 rounded-lg border border-gray-200">
                                    <div class="font-semibold text-gray-900" x-text="pattern.pattern.description"></div>
                                    <div class="text-sm text-gray-600 mt-1 flex items-center gap-4">
                                        <span>
                                            <i class="fas fa-repeat mr-1"></i>
                                            Frequency: <span class="font-medium" x-text="pattern.pattern.frequency"></span>
                                        </span>
                                        <span>
                                            <i class="fas fa-star mr-1"></i>
                                            Significance: <span class="font-medium" x-text="(pattern.pattern.significance * 100).toFixed(0) + '%'"></span>
                                        </span>
                                    </div>
                                </div>
                            </template>
                        </div>
                    </div>
                </div>

                <!-- Close Button -->
                <div class="mt-6 pt-4 border-t">
                    <button @click="selectedMemory = null" 
                            class="w-full px-4 py-2 bg-gray-100 text-gray-700 rounded-lg hover:bg-gray-200 transition">
                        Close
                    </button>
                </div>
            </div>
        </div>
    `;
}
