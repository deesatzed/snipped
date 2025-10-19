function insightsViewTemplate() {
    return `
        <div class="fade-in">
            <div class="bg-white rounded-lg shadow-md p-6 mb-6">
                <div class="flex items-center justify-between mb-6">
                    <h2 class="text-2xl font-bold text-gray-900">AI-Generated Insights</h2>
                    <button @click="generateInsights()" 
                            :disabled="isGeneratingInsights"
                            class="px-4 py-2 bg-purple-600 text-white rounded-lg hover:bg-purple-700 disabled:bg-gray-400">
                        <span x-show="!isGeneratingInsights">
                            <i class="fas fa-magic mr-2"></i>Generate Insights
                        </span>
                        <span x-show="isGeneratingInsights">
                            <i class="fas fa-spinner fa-spin mr-2"></i>Analyzing...
                        </span>
                    </button>
                </div>

                <!-- Timeframe Selector -->
                <div class="mb-6">
                    <label class="block text-sm font-medium text-gray-700 mb-2">Timeframe</label>
                    <select x-model="insightTimeframe" 
                            class="px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-purple-500">
                        <option value="last-week">Last Week</option>
                        <option value="last-month">Last Month</option>
                        <option value="last-quarter">Last Quarter</option>
                        <option value="last-year">Last Year</option>
                        <option value="all-time">All Time</option>
                    </select>
                </div>

                <!-- Insights List -->
                <div x-show="insights.length > 0" class="space-y-4">
                    <template x-for="insight in insights" :key="insight.title">
                        <div class="border border-gray-200 rounded-lg p-4 hover:shadow-md transition">
                            <div class="flex items-start justify-between mb-3">
                                <div class="flex-1">
                                    <h3 class="text-lg font-semibold text-gray-900" x-text="insight.title"></h3>
                                    <div class="flex items-center gap-3 mt-2">
                                        <span class="px-2 py-1 rounded text-xs font-semibold"
                                              :class="{
                                                  'bg-blue-100 text-blue-800': insight.insightType === 'trend',
                                                  'bg-green-100 text-green-800': insight.insightType === 'connection',
                                                  'bg-yellow-100 text-yellow-800': insight.insightType === 'behavioral',
                                                  'bg-purple-100 text-purple-800': insight.insightType === 'emotional',
                                                  'bg-red-100 text-red-800': insight.insightType === 'warning',
                                                  'bg-emerald-100 text-emerald-800': insight.insightType === 'celebration',
                                                  'bg-indigo-100 text-indigo-800': insight.insightType === 'recommendation'
                                              }"
                                              x-text="insight.insightType"></span>
                                        <span class="text-sm text-gray-600">
                                            Priority: <span class="font-semibold" x-text="insight.priority"></span>
                                        </span>
                                    </div>
                                </div>
                            </div>
                            <p class="text-gray-700 mb-3" x-text="insight.description"></p>
                            
                            <div x-show="insight.recommendations && insight.recommendations.length > 0" 
                                 class="mt-3 p-3 bg-blue-50 rounded-lg">
                                <div class="text-sm font-semibold text-blue-900 mb-2">Recommendations:</div>
                                <ul class="space-y-1">
                                    <template x-for="rec in insight.recommendations" :key="rec.action">
                                        <li class="text-sm text-blue-800">
                                            <i class="fas fa-arrow-right mr-2"></i><span x-text="rec.action"></span>
                                        </li>
                                    </template>
                                </ul>
                            </div>
                        </div>
                    </template>
                </div>

                <!-- Empty State -->
                <div x-show="insights.length === 0 && !isGeneratingInsights" class="text-center py-12">
                    <i class="fas fa-lightbulb text-6xl text-gray-300 mb-4"></i>
                    <p class="text-gray-600 text-lg">No insights generated yet</p>
                    <p class="text-gray-500 text-sm mt-2">Create some memories first, then generate insights</p>
                </div>
            </div>
        </div>
    `;
}
