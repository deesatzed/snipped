import { z } from 'zod';

// DKR Knowledge Unit Schema
export const DKRKnowledgeUnitSchema = z.object({
  id: z.string(),
  category: z.string(),
  major_category: z.string().optional(),
  minor_category: z.string().optional(),
  content: z.object({
    text: z.string(),
    summary: z.string().optional(),
  }),
  evidence: z.object({
    snippets: z.array(z.string()),
    pages: z.array(z.number()).optional(),
    paths: z.array(z.string()),
  }),
  entities: z.array(
    z.object({
      name: z.string(),
      type: z.string(),
      id: z.string().optional(),
    })
  ),
  relations: z.array(
    z.object({
      subject: z.string(),
      predicate: z.string(),
      object: z.string(),
    })
  ),
  confidence: z.number().min(0).max(1),
  metadata: z.record(z.unknown()).optional(),
});

export type DKRKnowledgeUnit = z.infer<typeof DKRKnowledgeUnitSchema>;

// DKR Query Response Schema
export const DKRQueryResponseSchema = z.object({
  answer: z.string(),
  citations: z.array(
    z.object({
      section_id: z.string(),
      text: z.string(),
      confidence: z.number(),
    })
  ),
  confidence: z.number(),
  metadata: z
    .object({
      sections_loaded: z.number(),
      tokens_used: z.number().optional(),
    })
    .optional(),
});

export type DKRQueryResponse = z.infer<typeof DKRQueryResponseSchema>;

// DKR Ingestion Request
export const DKRIngestionRequestSchema = z.object({
  source_id: z.string(),
  sections: z.array(
    z.object({
      file_id: z.string(),
      section_id: z.string(),
      label: z.string(),
      text: z.string(),
      entities: z.array(z.string()).optional(),
      metadata: z.record(z.unknown()).optional(),
    })
  ),
  domain: z.enum(['healthcare', 'generic', 'tsql']).default('tsql'),
});

export type DKRIngestionRequest = z.infer<typeof DKRIngestionRequestSchema>;

// DKR Ingestion Response
export const DKRIngestionResponseSchema = z.object({
  status: z.enum(['success', 'partial', 'failed']),
  ku_count: z.number(),
  entity_count: z.number(),
  relation_count: z.number(),
  knowledge_units: z.array(DKRKnowledgeUnitSchema),
  errors: z.array(z.string()).optional(),
});

export type DKRIngestionResponse = z.infer<typeof DKRIngestionResponseSchema>;

// DKR Health Response
export const DKRHealthResponseSchema = z.object({
  status: z.string(),
  version: z.string().optional(),
  timestamp: z.string().optional(),
});

export type DKRHealthResponse = z.infer<typeof DKRHealthResponseSchema>;
