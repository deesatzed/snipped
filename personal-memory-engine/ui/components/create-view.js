function createViewTemplate() {
    return `
        <div class="fade-in">
            <div class="bg-white rounded-lg shadow-md p-6">
                <h2 class="text-2xl font-bold text-gray-900 mb-6">Create New Memory</h2>
                
                <form @submit.prevent="createMemory()">
                    <!-- Title -->
                    <div class="mb-4">
                        <label class="block text-sm font-medium text-gray-700 mb-2">Title</label>
                        <input type="text" 
                               x-model="newMemory.title" 
                               placeholder="e.g., Morning Reflection - Oct 18"
                               class="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-purple-500 focus:border-transparent"
                               required>
                    </div>

                    <!-- Content -->
                    <div class="mb-4">
                        <label class="block text-sm font-medium text-gray-700 mb-2">Content</label>
                        <textarea x-model="newMemory.content" 
                                  rows="10"
                                  placeholder="Write your thoughts, reflections, or notes here..."
                                  class="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-purple-500 focus:border-transparent"
                                  required></textarea>
                        <div class="text-sm text-gray-500 mt-1" x-text="newMemory.content.length + ' characters'"></div>
                    </div>

                    <!-- Source Type -->
                    <div class="mb-4">
                        <label class="block text-sm font-medium text-gray-700 mb-2">Source Type</label>
                        <select x-model="newMemory.sourceType" 
                                class="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-purple-500 focus:border-transparent">
                            <option value="journal">Journal Entry</option>
                            <option value="note">Note</option>
                            <option value="transcript">Transcript</option>
                            <option value="voice-memo">Voice Memo</option>
                            <option value="meeting-notes">Meeting Notes</option>
                        </select>
                    </div>

                    <!-- Date -->
                    <div class="mb-6">
                        <label class="block text-sm font-medium text-gray-700 mb-2">Date</label>
                        <input type="datetime-local" 
                               x-model="newMemory.originalDate" 
                               class="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-purple-500 focus:border-transparent"
                               required>
                    </div>

                    <!-- Submit Button -->
                    <div class="flex gap-4">
                        <button type="submit" 
                                :disabled="isSubmitting"
                                class="flex-1 bg-purple-600 text-white px-6 py-3 rounded-lg font-semibold hover:bg-purple-700 disabled:bg-gray-400 disabled:cursor-not-allowed transition">
                            <span x-show="!isSubmitting">
                                <i class="fas fa-save mr-2"></i>Create Memory
                            </span>
                            <span x-show="isSubmitting">
                                <i class="fas fa-spinner fa-spin mr-2"></i>Creating...
                            </span>
                        </button>
                        <button type="button" 
                                @click="resetForm()"
                                class="px-6 py-3 border border-gray-300 rounded-lg font-semibold hover:bg-gray-50 transition">
                            Clear
                        </button>
                    </div>
                </form>

                <!-- Success Message -->
                <div x-show="successMessage" 
                     x-transition
                     class="mt-4 p-4 bg-green-50 border border-green-200 rounded-lg">
                    <div class="flex items-center gap-2 text-green-800">
                        <i class="fas fa-check-circle"></i>
                        <span x-text="successMessage"></span>
                    </div>
                </div>

                <!-- Error Message -->
                <div x-show="errorMessage" 
                     x-transition
                     class="mt-4 p-4 bg-red-50 border border-red-200 rounded-lg">
                    <div class="flex items-center gap-2 text-red-800">
                        <i class="fas fa-exclamation-circle"></i>
                        <span x-text="errorMessage"></span>
                    </div>
                </div>
            </div>
        </div>
    `;
}
