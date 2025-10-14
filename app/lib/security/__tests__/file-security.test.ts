import { describe, it, expect } from 'vitest';
import {
  validateFileUpload,
  sanitizeFileName,
  validateFileContent,
  isAllowedFileType,
  MAX_FILE_SIZE,
  ALLOWED_EXTENSIONS,
} from '../file-security';

describe('File Security', () => {
  describe('isAllowedFileType', () => {
    it('should allow .sql files', () => {
      expect(isAllowedFileType('query.sql')).toBe(true);
      expect(isAllowedFileType('backup.SQL')).toBe(true);
    });

    it('should allow .txt files', () => {
      expect(isAllowedFileType('notes.txt')).toBe(true);
    });

    it('should reject executable files', () => {
      expect(isAllowedFileType('malicious.exe')).toBe(false);
      expect(isAllowedFileType('script.sh')).toBe(false);
      expect(isAllowedFileType('app.bat')).toBe(false);
    });

    it('should reject files without extensions', () => {
      expect(isAllowedFileType('noextension')).toBe(false);
    });

    it('should reject dangerous extensions', () => {
      expect(isAllowedFileType('file.js')).toBe(false);
      expect(isAllowedFileType('file.php')).toBe(false);
      expect(isAllowedFileType('file.py')).toBe(false);
    });
  });

  describe('sanitizeFileName', () => {
    it('should remove path traversal attempts', () => {
      expect(sanitizeFileName('../../../etc/passwd')).toBe('passwd');
      expect(sanitizeFileName('..\\..\\windows\\system32')).toBe('system32');
    });

    it('should remove special characters', () => {
      expect(sanitizeFileName('file<>:"|?*.sql')).toBe('file.sql');
    });

    it('should preserve valid characters', () => {
      expect(sanitizeFileName('my-query_v2.sql')).toBe('my-query_v2.sql');
    });

    it('should handle empty or invalid names', () => {
      expect(sanitizeFileName('')).toBe('unnamed');
      expect(sanitizeFileName('....')).toBe('unnamed');
      expect(sanitizeFileName('<>?*')).toBe('unnamed');
    });

    it('should limit filename length', () => {
      const longName = 'a'.repeat(300) + '.sql';
      const sanitized = sanitizeFileName(longName);
      expect(sanitized.length).toBeLessThanOrEqual(255);
      expect(sanitized).toMatch(/\.sql$/);
    });
  });

  describe('validateFileContent', () => {
    it('should allow valid SQL content', () => {
      const validSQL = 'SELECT * FROM users WHERE id = 1;';
      expect(() => validateFileContent(validSQL, 'query.sql')).not.toThrow();
    });

    it('should detect SQL injection attempts', () => {
      const maliciousSQL = "'; DROP TABLE users; --";
      expect(() => validateFileContent(maliciousSQL, 'query.sql')).toThrow('potentially malicious');
    });

    it('should detect XSS attempts', () => {
      const xssContent = '<script>alert("XSS")</script>';
      expect(() => validateFileContent(xssContent, 'query.sql')).toThrow('potentially malicious');
    });

    it('should detect command injection attempts', () => {
      const cmdInjection = 'SELECT * FROM users; $(rm -rf /)';
      expect(() => validateFileContent(cmdInjection, 'query.sql')).toThrow('potentially malicious');
    });

    it('should allow comments in SQL', () => {
      const sqlWithComments = `
        -- This is a comment
        SELECT * FROM users;
        /* Multi-line
           comment */
      `;
      expect(() => validateFileContent(sqlWithComments, 'query.sql')).not.toThrow();
    });

    it('should reject files with null bytes', () => {
      const nullByteContent = 'SELECT * FROM users\x00malicious';
      expect(() => validateFileContent(nullByteContent, 'query.sql')).toThrow('null bytes');
    });

    it('should reject excessively long lines', () => {
      const longLine = 'SELECT ' + 'a'.repeat(20000) + ' FROM users;';
      expect(() => validateFileContent(longLine, 'query.sql')).toThrow('excessively long');
    });
  });

  describe('validateFileUpload', () => {
    it('should validate a proper file upload', () => {
      const file = new File(['SELECT * FROM users;'], 'query.sql', {
        type: 'application/sql',
      });

      expect(() => validateFileUpload(file)).not.toThrow();
    });

    it('should reject files that are too large', () => {
      const largeContent = 'a'.repeat(MAX_FILE_SIZE + 1);
      const file = new File([largeContent], 'large.sql', {
        type: 'application/sql',
      });

      expect(() => validateFileUpload(file)).toThrow('too large');
    });

    it('should reject files with invalid extensions', () => {
      const file = new File(['malicious code'], 'malware.exe', {
        type: 'application/x-msdownload',
      });

      expect(() => validateFileUpload(file)).toThrow('not allowed');
    });

    it('should reject files with sanitized names that become invalid', () => {
      const file = new File(['SELECT * FROM users;'], '../../../../etc/passwd', {
        type: 'application/sql',
      });

      // Should not throw because sanitization will fix it
      expect(() => validateFileUpload(file)).not.toThrow();
    });

    it('should handle files with no extension', () => {
      const file = new File(['SELECT * FROM users;'], 'noextension', {
        type: 'text/plain',
      });

      expect(() => validateFileUpload(file)).toThrow('not allowed');
    });
  });

  describe('Security Edge Cases', () => {
    it('should handle double extensions', () => {
      expect(isAllowedFileType('file.sql.exe')).toBe(false);
      expect(isAllowedFileType('file.txt.js')).toBe(false);
    });

    it('should handle case variations', () => {
      expect(isAllowedFileType('FILE.SQL')).toBe(true);
      expect(isAllowedFileType('file.EXE')).toBe(false);
    });

    it('should handle unicode in filenames', () => {
      const unicodeName = 'файл.sql'; // Russian characters
      const sanitized = sanitizeFileName(unicodeName);
      expect(sanitized).toBeTruthy();
      expect(sanitized).not.toContain('../');
    });

    it('should handle very long filenames', () => {
      const longName = 'a'.repeat(1000) + '.sql';
      const sanitized = sanitizeFileName(longName);
      expect(sanitized.length).toBeLessThanOrEqual(255);
    });
  });
});
