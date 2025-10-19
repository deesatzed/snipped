/**
 * Ollama Client - Local LLM Integration
 * Provides privacy-first AI features for ClipMind
 */

import axios, { AxiosInstance } from 'axios';

export interface OllamaModel {
  name: string;
  size: string;
  digest: string;
  modified: string;
}

export interface GenerateOptions {
  model: string;
  prompt: string;
  stream?: boolean;
  temperature?: number;
  max_tokens?: number;
  system?: string;
}

export interface GenerateResponse {
  model: string;
  response: string;
  done: boolean;
  context?: number[];
  total_duration?: number;
  load_duration?: number;
  prompt_eval_count?: number;
  eval_count?: number;
}

export class OllamaClient {
  private client: AxiosInstance;
  private baseURL: string;
  private isAvailable: boolean = false;
  private defaultModel: string = 'q34'; // User's Qwen model

  constructor(baseURL: string = 'http://localhost:11434') {
    this.baseURL = baseURL;
    this.client = axios.create({
      baseURL,
      timeout: 30000,
      headers: {
        'Content-Type': 'application/json',
      },
    });
  }

  /**
   * Check if Ollama is running and available
   */
  async checkAvailability(): Promise<boolean> {
    try {
      const response = await this.client.get('/api/tags');
      this.isAvailable = response.status === 200;
      return this.isAvailable;
    } catch (error) {
      this.isAvailable = false;
      return false;
    }
  }

  /**
   * List available models
   */
  async listModels(): Promise<OllamaModel[]> {
    try {
      const response = await this.client.get('/api/tags');
      return response.data.models || [];
    } catch (error) {
      console.error('Error listing Ollama models:', error);
      return [];
    }
  }

  /**
   * Pull a model from Ollama library
   */
  async pullModel(modelName: string): Promise<void> {
    try {
      await this.client.post('/api/pull', {
        name: modelName,
        stream: false,
      });
      console.log(`✓ Model ${modelName} pulled successfully`);
    } catch (error) {
      console.error(`Error pulling model ${modelName}:`, error);
      throw error;
    }
  }

  /**
   * Check if a specific model is available
   */
  async hasModel(modelName: string): Promise<boolean> {
    const models = await this.listModels();
    return models.some(m => m.name === modelName || m.name.startsWith(modelName));
  }

  /**
   * Generate completion using Ollama
   */
  async generate(options: GenerateOptions): Promise<GenerateResponse> {
    try {
      const response = await this.client.post('/api/generate', {
        model: options.model || this.defaultModel,
        prompt: options.prompt,
        stream: options.stream ?? false,
        system: options.system,
        options: {
          temperature: options.temperature ?? 0.7,
          num_predict: options.max_tokens ?? 500,
        },
      });

      return response.data;
    } catch (error) {
      console.error('Error generating completion:', error);
      throw error;
    }
  }

  /**
   * Generate with retry logic
   */
  async generateWithRetry(
    options: GenerateOptions,
    maxRetries: number = 3
  ): Promise<GenerateResponse> {
    let lastError: Error | null = null;

    for (let i = 0; i < maxRetries; i++) {
      try {
        return await this.generate(options);
      } catch (error) {
        lastError = error as Error;
        console.warn(`Retry ${i + 1}/${maxRetries} failed:`, error);
        await new Promise(resolve => setTimeout(resolve, 1000 * (i + 1)));
      }
    }

    throw lastError || new Error('Max retries exceeded');
  }

  /**
   * Ensure required model is available
   */
  async ensureModel(modelName: string): Promise<boolean> {
    if (await this.hasModel(modelName)) {
      return true;
    }

    console.log(`Model ${modelName} not found, pulling...`);
    try {
      await this.pullModel(modelName);
      return true;
    } catch (error) {
      console.error(`Failed to pull model ${modelName}:`, error);
      return false;
    }
  }

  /**
   * Get recommended model for task
   */
  getRecommendedModel(task: 'pattern' | 'snippet' | 'search' | 'code' | 'diff'): string {
    // Use q34 (Qwen model) for all tasks since that's what's available
    return 'q34';
  }

  /**
   * Check service status
   */
  getStatus(): { available: boolean; baseURL: string; defaultModel: string } {
    return {
      available: this.isAvailable,
      baseURL: this.baseURL,
      defaultModel: this.defaultModel,
    };
  }

  /**
   * Set default model
   */
  setDefaultModel(modelName: string): void {
    this.defaultModel = modelName;
  }
}

// Singleton instance
let ollamaInstance: OllamaClient | null = null;

export function getOllamaClient(): OllamaClient {
  if (!ollamaInstance) {
    ollamaInstance = new OllamaClient();
  }
  return ollamaInstance;
}

export default OllamaClient;
