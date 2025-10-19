/**
 * ClipMind - Clipboard Monitoring Service
 * Monitors system clipboard and sends entries to API
 */

import { exec } from 'child_process';
import { promisify } from 'util';
import crypto from 'crypto';

const execAsync = promisify(exec);

interface ClipboardEntry {
  content: string;
  contentHash: string;
  contentType: string;
  detectedLanguage?: string;
  size: number;
  charCount: number;
  wordCount?: number;
  lineCount?: number;
  appSource?: string;
  containsSensitive: boolean;
  securityRisk?: string;
}

export class ClipboardMonitor {
  private lastHash: string | null = null;
  private pollInterval: number;
  private isRunning: boolean = false;
  private timer: NodeJS.Timeout | null = null;
  private apiUrl: string;
  private userId: string;

  constructor(options: {
    pollInterval?: number;
    apiUrl: string;
    userId: string;
  }) {
    this.pollInterval = options.pollInterval || 500; // Check every 500ms
    this.apiUrl = options.apiUrl;
    this.userId = options.userId;
  }

  /**
   * Start monitoring clipboard
   */
  async start(): Promise<void> {
    if (this.isRunning) {
      console.warn('Clipboard monitor is already running');
      return;
    }

    this.isRunning = true;
    console.log('🎯 ClipMind clipboard monitor started');
    
    // Initial read
    await this.checkClipboard();
    
    // Start polling
    this.timer = setInterval(() => this.checkClipboard(), this.pollInterval);
  }

  /**
   * Stop monitoring
   */
  stop(): void {
    if (this.timer) {
      clearInterval(this.timer);
      this.timer = null;
    }
    this.isRunning = false;
    console.log('🛑 ClipMind clipboard monitor stopped');
  }

  /**
   * Check clipboard for changes
   */
  private async checkClipboard(): Promise<void> {
    try {
      const content = await this.readClipboard();
      
      if (!content || content.trim().length === 0) {
        return; // Empty clipboard
      }

      const hash = this.hashContent(content);
      
      // Only process if content changed
      if (hash !== this.lastHash) {
        this.lastHash = hash;
        await this.processClipboardEntry(content, hash);
      }
    } catch (error) {
      console.error('Error checking clipboard:', error);
    }
  }

  /**
   * Read clipboard content (cross-platform)
   */
  private async readClipboard(): Promise<string> {
    try {
      // macOS
      if (process.platform === 'darwin') {
        const { stdout } = await execAsync('pbpaste');
        return stdout;
      }
      
      // Linux (with xclip)
      if (process.platform === 'linux') {
        const { stdout } = await execAsync('xclip -selection clipboard -o');
        return stdout;
      }
      
      // Windows (with PowerShell)
      if (process.platform === 'win32') {
        const { stdout } = await execAsync('powershell -command "Get-Clipboard"');
        return stdout;
      }
      
      throw new Error(`Unsupported platform: ${process.platform}`);
    } catch (error) {
      // Clipboard might be empty or inaccessible
      return '';
    }
  }

  /**
   * Write to clipboard (for snippet expansion)
   */
  private async writeClipboard(content: string): Promise<void> {
    try {
      if (process.platform === 'darwin') {
        await execAsync(`echo "${content.replace(/"/g, '\\"')}" | pbcopy`);
      } else if (process.platform === 'linux') {
        await execAsync(`echo "${content.replace(/"/g, '\\"')}" | xclip -selection clipboard`);
      } else if (process.platform === 'win32') {
        await execAsync(`echo "${content.replace(/"/g, '\\"')}" | clip`);
      }
    } catch (error) {
      console.error('Error writing to clipboard:', error);
    }
  }

  /**
   * Hash content for deduplication
   */
  private hashContent(content: string): string {
    return crypto
      .createHash('sha256')
      .update(content)
      .digest('hex');
  }

  /**
   * Process clipboard entry
   */
  private async processClipboardEntry(content: string, hash: string): Promise<void> {
    const entry = this.analyzeContent(content, hash);
    
    // Log to console (for debugging)
    console.log(`📋 Clipboard: ${entry.contentType} (${entry.charCount} chars)`);
    
    // Send to API
    try {
      await this.sendToAPI(entry);
      
      // Show security warning if needed
      if (entry.containsSensitive) {
        this.showSecurityWarning(entry);
      }
    } catch (error) {
      console.error('Error sending to API:', error);
    }
  }

  /**
   * Analyze clipboard content
   */
  private analyzeContent(content: string, hash: string): ClipboardEntry {
    const entry: ClipboardEntry = {
      content,
      contentHash: hash,
      contentType: 'text',
      size: Buffer.byteLength(content, 'utf8'),
      charCount: content.length,
      containsSensitive: false,
    };

    // Count words
    entry.wordCount = content.split(/\s+/).filter(w => w.length > 0).length;
    
    // Count lines
    entry.lineCount = content.split('\n').length;

    // Detect content type
    entry.contentType = this.detectContentType(content);
    
    // Detect language for code
    if (entry.contentType === 'code') {
      entry.detectedLanguage = this.detectLanguage(content);
    }

    // Security scanning
    const securityCheck = this.checkSecurity(content);
    entry.containsSensitive = securityCheck.isSensitive;
    entry.securityRisk = securityCheck.risk;

    // Try to detect source app (macOS only)
    if (process.platform === 'darwin') {
      entry.appSource = this.detectSourceApp();
    }

    return entry;
  }

  /**
   * Detect content type
   */
  private detectContentType(content: string): string {
    // URL
    if (/^https?:\/\//i.test(content.trim())) {
      return 'link';
    }

    // Email
    if (/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(content.trim())) {
      return 'email';
    }

    // Phone number
    if (/^[\d\s\-\(\)\+]{10,}$/.test(content.trim())) {
      return 'phone';
    }

    // Code patterns
    const codePatterns = [
      /^(function|const|let|var|class|def|import|from|select|insert|update)/i,
      /[{}\[\]();]/,
      /^\s*(\/\/|\/\*|#|<!--)/,
      /=>/,
    ];
    
    if (codePatterns.some(pattern => pattern.test(content))) {
      return 'code';
    }

    // Image data URL
    if (/^data:image\//i.test(content)) {
      return 'image';
    }

    // Default to text
    return 'text';
  }

  /**
   * Detect programming language
   */
  private detectLanguage(content: string): string | undefined {
    const patterns: Record<string, RegExp[]> = {
      javascript: [/^(const|let|var|function|=>)/, /console\.log/, /require\(/, /import\s+.*from/],
      typescript: [/:\s*(string|number|boolean|any)/, /interface\s+\w+/, /type\s+\w+\s*=/],
      python: [/^(def|class|import|from|print)/, /:\s*$/, /__\w+__/],
      sql: [/^(select|insert|update|delete|create|alter)\s+/i, /from\s+\w+/i, /where\s+/i],
      java: [/^(public|private|protected|class)/, /System\.out/, /void\s+\w+\(/],
      go: [/^(func|package|import)/, /fmt\.Print/, /:=\s*/],
      rust: [/^(fn|let|mut|pub)/, /println!/, /Result</, /Option</],
      bash: [/^#!/, /echo\s+/, /\$\{?\w+/, /\|\s*\w+/],
      css: [/\{[^}]*:[^}]*\}/, /^\.[\w-]+/, /@media/, /^#[\w-]+/],
      html: [/<\w+[^>]*>/, /<\/\w+>/, /<!DOCTYPE/i],
      json: [/^\s*[\{\[]/, /"[^"]+"\s*:\s*/, /^\s*"[^"]+"\s*$/],
      yaml: [/^\s*\w+:\s*/, /^-\s+\w+/, /^\s*#/],
      markdown: [/^#+\s+/, /\[.*\]\(.*\)/, /^[*\-]\s+/, /```/],
    };

    for (const [lang, regexes] of Object.entries(patterns)) {
      if (regexes.some(regex => regex.test(content))) {
        return lang;
      }
    }

    return undefined;
  }

  /**
   * Security scanning
   */
  private checkSecurity(content: string): { isSensitive: boolean; risk?: string } {
    const sensitivePatterns = [
      { pattern: /sk-[a-zA-Z0-9]{48}/, type: 'OpenAI API Key', risk: 'critical' },
      { pattern: /ghp_[a-zA-Z0-9]{36}/, type: 'GitHub Token', risk: 'critical' },
      { pattern: /AKIA[0-9A-Z]{16}/, type: 'AWS Access Key', risk: 'critical' },
      { pattern: /AIza[0-9A-Za-z\-_]{35}/, type: 'Google API Key', risk: 'critical' },
      { pattern: /(password|passwd|pwd)\s*[:=]\s*\S+/i, type: 'Password', risk: 'high' },
      { pattern: /\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b/, type: 'Email', risk: 'low' },
      { pattern: /\b\d{3}[-.]?\d{2}[-.]?\d{4}\b/, type: 'SSN', risk: 'critical' },
      { pattern: /\b\d{16}\b/, type: 'Credit Card', risk: 'critical' },
      { pattern: /Bearer\s+[A-Za-z0-9\-._~+\/]+/i, type: 'Bearer Token', risk: 'high' },
    ];

    for (const { pattern, type, risk } of sensitivePatterns) {
      if (pattern.test(content)) {
        return { isSensitive: true, risk };
      }
    }

    return { isSensitive: false };
  }

  /**
   * Detect source application (macOS only)
   */
  private detectSourceApp(): string | undefined {
    // This would require additional macOS APIs
    // For now, return undefined
    return undefined;
  }

  /**
   * Send clipboard entry to API
   */
  private async sendToAPI(entry: ClipboardEntry): Promise<void> {
    const response = await fetch(`${this.apiUrl}/api/clipboard`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        ...entry,
        userId: this.userId,
      }),
    });

    if (!response.ok) {
      throw new Error(`API error: ${response.statusText}`);
    }
  }

  /**
   * Show security warning
   */
  private showSecurityWarning(entry: ClipboardEntry): void {
    console.warn(`⚠️  SECURITY WARNING: Detected sensitive data in clipboard (${entry.securityRisk})`);
    console.warn('   Consider removing sensitive data from clipboard');
    
    // TODO: Show system notification on desktop
  }
}

// CLI interface
if (require.main === module) {
  const monitor = new ClipboardMonitor({
    apiUrl: process.env.API_URL || 'http://localhost:3000',
    userId: process.env.USER_ID || 'default-user',
    pollInterval: 500,
  });

  monitor.start();

  // Graceful shutdown
  process.on('SIGINT', () => {
    monitor.stop();
    process.exit(0);
  });

  process.on('SIGTERM', () => {
    monitor.stop();
    process.exit(0);
  });
}

export default ClipboardMonitor;
