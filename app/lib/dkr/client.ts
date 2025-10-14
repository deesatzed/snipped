import { z } from 'zod';
import {
  DKRIngestionRequest,
  DKRIngestionResponse,
  DKRIngestionResponseSchema,
  DKRQueryResponse,
  DKRQueryResponseSchema,
  DKRHealthResponse,
  DKRHealthResponseSchema,
} from './types';

export class DKRClientError extends Error {
  constructor(
    message: string,
    public statusCode?: number,
    public details?: unknown
  ) {
    super(message);
    this.name = 'DKRClientError';
  }
}

export interface DKRClientConfig {
  baseUrl?: string;
  timeout?: number;
  apiKey?: string;
  headers?: Record<string, string>;
}

export class DKRClient {
  private baseUrl: string;
  private timeout: number;
  private headers: Record<string, string>;

  constructor(config: DKRClientConfig = {}) {
    this.baseUrl =
      config.baseUrl ||
      process.env.DKR_SERVICE_URL ||
      'http://localhost:8000';
    this.timeout = config.timeout || 30000; // 30 seconds
    this.headers = {
      'Content-Type': 'application/json',
      'X-User-Region': 'US',
      'X-PHI-Clearance': 'true',
      'X-PII-Clearance': 'true',
      ...config.headers,
    };
  }

  private async fetch<T>(
    endpoint: string,
    options: RequestInit = {},
    schema?: z.ZodSchema<T>
  ): Promise<T> {
    const controller = new AbortController();
    const timeoutId = setTimeout(() => controller.abort(), this.timeout);

    try {
      const response = await fetch(`${this.baseUrl}${endpoint}`, {
        ...options,
        headers: {
          ...this.headers,
          ...options.headers,
        },
        signal: controller.signal,
      });

      clearTimeout(timeoutId);

      if (!response.ok) {
        const errorText = await response.text();
        throw new DKRClientError(
          `DKR service error: ${response.statusText}`,
          response.status,
          errorText
        );
      }

      const data = await response.json();

      // Validate response if schema provided
      if (schema) {
        return schema.parse(data);
      }

      return data as T;
    } catch (error) {
      clearTimeout(timeoutId);

      if (error instanceof DKRClientError) {
        throw error;
      }

      if ((error as Error).name === 'AbortError') {
        throw new DKRClientError('DKR service timeout');
      }

      throw new DKRClientError(
        `DKR service unavailable: ${(error as Error).message}`,
        undefined,
        error
      );
    }
  }

  /**
   * Query the DKR system with a natural language question
   */
  async query(question: string): Promise<DKRQueryResponse> {
    return this.fetch(
      '/query',
      {
        method: 'POST',
        body: JSON.stringify({ question }),
      },
      DKRQueryResponseSchema
    );
  }

  /**
   * Ingest a snippet into the DKR system for KU extraction
   */
  async ingest(request: DKRIngestionRequest): Promise<DKRIngestionResponse> {
    return this.fetch(
      '/ingest',
      {
        method: 'POST',
        body: JSON.stringify(request),
      },
      DKRIngestionResponseSchema
    );
  }

  /**
   * Health check for DKR service
   */
  async health(): Promise<DKRHealthResponse> {
    return this.fetch('/health', { method: 'GET' }, DKRHealthResponseSchema);
  }

  /**
   * Get metadata about the knowledge base
   */
  async meta(): Promise<unknown> {
    return this.fetch('/meta', { method: 'GET' });
  }

  /**
   * Check if DKR service is available
   */
  async isAvailable(): Promise<boolean> {
    try {
      const health = await this.health();
      return health.status === 'healthy';
    } catch {
      return false;
    }
  }
}

// Singleton instance
let dkrClientInstance: DKRClient | null = null;

export function getDKRClient(config?: DKRClientConfig): DKRClient {
  if (!dkrClientInstance) {
    dkrClientInstance = new DKRClient(config);
  }
  return dkrClientInstance;
}

/**
 * Reset the singleton instance (useful for testing)
 */
export function resetDKRClient(): void {
  dkrClientInstance = null;
}
