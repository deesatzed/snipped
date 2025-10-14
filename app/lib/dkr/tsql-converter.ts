import { Snippet } from '@prisma/client';
import { DKRIngestionRequest } from './types';

export interface TSQLSection {
  type: 'CTE' | 'SELECT' | 'JOIN' | 'WHERE' | 'PROCEDURE' | 'FUNCTION' | 'VIEW' | 'FULL';
  label: string;
  text: string;
  lineStart: number;
  lineEnd: number;
}

export class TSQLConverter {
  /**
   * Convert a Snippet to DKR ingestion format
   */
  static snippetToDKRFormat(snippet: Snippet): DKRIngestionRequest {
    const sections = this.extractSections(snippet);

    return {
      source_id: snippet.id,
      domain: 'tsql',
      sections: sections.map((section, index) => ({
        file_id: snippet.id,
        section_id: `${snippet.id}_sec_${index}`,
        label: section.label,
        text: section.text,
        entities: this.extractEntities(section.text),
        metadata: {
          type: section.type,
          lineStart: section.lineStart,
          lineEnd: section.lineEnd,
          dialect: snippet.sqlDialect,
          fileName: snippet.fileName,
          title: snippet.title,
        },
      })),
    };
  }

  /**
   * Extract logical sections from T-SQL snippet
   */
  private static extractSections(snippet: Snippet): TSQLSection[] {
    const sections: TSQLSection[] = [];
    const sql = snippet.content;
    const lines = sql.split('\n');

    // Strategy 1: Look for stored procedures
    const procMatch = sql.match(/CREATE\s+(OR\s+ALTER\s+)?PROCEDURE\s+([\w\.\[\]]+)/i);
    if (procMatch) {
      const procName = procMatch[2].replace(/[\[\]]/g, '');
      sections.push({
        type: 'PROCEDURE',
        label: `Stored Procedure: ${procName}`,
        text: sql,
        lineStart: 1,
        lineEnd: lines.length,
      });
      return sections; // Procedure is the whole snippet
    }

    // Strategy 2: Look for functions
    const funcMatch = sql.match(/CREATE\s+(OR\s+ALTER\s+)?FUNCTION\s+([\w\.\[\]]+)/i);
    if (funcMatch) {
      const funcName = funcMatch[2].replace(/[\[\]]/g, '');
      sections.push({
        type: 'FUNCTION',
        label: `Function: ${funcName}`,
        text: sql,
        lineStart: 1,
        lineEnd: lines.length,
      });
      return sections; // Function is the whole snippet
    }

    // Strategy 3: Look for views
    const viewMatch = sql.match(/CREATE\s+(OR\s+ALTER\s+)?VIEW\s+([\w\.\[\]]+)/i);
    if (viewMatch) {
      const viewName = viewMatch[2].replace(/[\[\]]/g, '');
      sections.push({
        type: 'VIEW',
        label: `View: ${viewName}`,
        text: sql,
        lineStart: 1,
        lineEnd: lines.length,
      });
      return sections; // View is the whole snippet
    }

    // Strategy 4: Look for CTEs
    const cteMatches = Array.from(sql.matchAll(/WITH\s+([\w]+)\s+AS\s*\(/gi));
    if (cteMatches.length > 0) {
      for (const match of cteMatches) {
        const cteName = match[1];
        const cteStart = match.index || 0;
        const cteEnd = this.findMatchingParenthesis(sql, cteStart + match[0].length);

        if (cteEnd > cteStart) {
          const cteText = sql.substring(cteStart, cteEnd + 1);
          sections.push({
            type: 'CTE',
            label: `CTE: ${cteName}`,
            text: cteText,
            lineStart: sql.substring(0, cteStart).split('\n').length,
            lineEnd: sql.substring(0, cteEnd).split('\n').length,
          });
        }
      }
    }

    // Strategy 5: Extract major SELECT statements
    const selectMatches = Array.from(sql.matchAll(/\bSELECT\b/gi));
    if (selectMatches.length > 0 && sections.length === 0) {
      // Only extract SELECTs if no CTEs found (to avoid duplicates)
      for (let i = 0; i < selectMatches.length; i++) {
        const match = selectMatches[i];
        const selectStart = match.index || 0;
        const nextSelect = selectMatches[i + 1]?.index || sql.length;
        
        // Find end of this SELECT (next SELECT or semicolon or end)
        const semicolonPos = sql.indexOf(';', selectStart);
        const selectEnd = semicolonPos > 0 && semicolonPos < nextSelect 
          ? semicolonPos + 1 
          : nextSelect;

        const selectText = sql.substring(selectStart, selectEnd).trim();

        if (selectText.length > 20) {
          // Ignore tiny selects
          sections.push({
            type: 'SELECT',
            label: `SELECT statement ${i + 1}`,
            text: selectText,
            lineStart: sql.substring(0, selectStart).split('\n').length,
            lineEnd: sql.substring(0, selectEnd).split('\n').length,
          });
        }
      }
    }

    // If no sections found, treat entire snippet as one section
    if (sections.length === 0) {
      sections.push({
        type: 'FULL',
        label: snippet.title || 'T-SQL Snippet',
        text: sql,
        lineStart: 1,
        lineEnd: lines.length,
      });
    }

    return sections;
  }

  /**
   * Find matching closing parenthesis
   */
  private static findMatchingParenthesis(text: string, startPos: number): number {
    let depth = 1;
    let pos = startPos;

    while (pos < text.length && depth > 0) {
      if (text[pos] === '(') depth++;
      if (text[pos] === ')') depth--;
      pos++;
    }

    return depth === 0 ? pos - 1 : -1;
  }

  /**
   * Extract T-SQL entities (tables, columns, functions)
   */
  private static extractEntities(sql: string): string[] {
    const entities: string[] = [];

    // Extract table names after FROM/JOIN
    const tableMatches = sql.matchAll(/(?:FROM|JOIN)\s+([\w\[\]\.]+)/gi);
    for (const match of tableMatches) {
      const tableName = match[1].replace(/[\[\]]/g, '');
      entities.push(tableName);
    }

    // Extract column names in SELECT clause
    const selectMatch = sql.match(/SELECT\s+(.*?)\s+FROM/is);
    if (selectMatch) {
      const columns = selectMatch[1]
        .split(',')
        .map(c => c.trim())
        .filter(c => c && !c.includes('*') && c.length < 50); // Filter out complex expressions
      
      entities.push(...columns.slice(0, 10)); // Limit to first 10 columns
    }

    // Extract common T-SQL functions
    const functionMatches = sql.matchAll(/\b(COUNT|SUM|AVG|MAX|MIN|COALESCE|ISNULL|CAST|CONVERT|DATEADD|DATEDIFF|GETDATE|SUBSTRING|LEN|UPPER|LOWER|TRIM)\s*\(/gi);
    for (const match of functionMatches) {
      entities.push(match[1].toUpperCase());
    }

    // Extract WHERE clause conditions (table.column references)
    const whereMatches = sql.matchAll(/\b([\w]+)\.([\w]+)\s*[=<>]/gi);
    for (const match of whereMatches) {
      entities.push(`${match[1]}.${match[2]}`);
    }

    // Remove duplicates and return
    return [...new Set(entities)];
  }

  /**
   * Estimate complexity of T-SQL snippet
   */
  static estimateComplexity(snippet: Snippet): 'low' | 'medium' | 'high' {
    const sql = snippet.content.toLowerCase();
    let score = 0;

    // Complexity indicators
    if (sql.includes('with') && sql.includes('as (')) score += 2; // CTEs
    if (sql.match(/join/g)?.length || 0 > 2) score += 2; // Multiple joins
    if (sql.includes('cursor')) score += 3; // Cursors
    if (sql.includes('while') || sql.includes('loop')) score += 2; // Loops
    if (sql.includes('transaction')) score += 1; // Transactions
    if (sql.includes('try') && sql.includes('catch')) score += 1; // Error handling
    if (sql.match(/select/g)?.length || 0 > 3) score += 1; // Multiple selects
    if (sql.includes('pivot') || sql.includes('unpivot')) score += 2; // Pivot operations

    if (score >= 6) return 'high';
    if (score >= 3) return 'medium';
    return 'low';
  }

  /**
   * Extract primary purpose from snippet
   */
  static extractPurpose(snippet: Snippet): string {
    const sql = snippet.content.toLowerCase();
    
    if (sql.includes('create procedure')) return 'Stored procedure for data operations';
    if (sql.includes('create function')) return 'User-defined function';
    if (sql.includes('create view')) return 'Database view definition';
    if (sql.includes('insert into')) return 'Data insertion query';
    if (sql.includes('update')) return 'Data update query';
    if (sql.includes('delete from')) return 'Data deletion query';
    if (sql.includes('select') && sql.includes('join')) return 'Data retrieval with joins';
    if (sql.includes('select')) return 'Data retrieval query';
    
    return snippet.purpose || 'T-SQL query';
  }
}
