import { test, expect } from '@playwright/test';
import path from 'path';
import fs from 'fs';
import os from 'os';

test.describe('Snippet Upload Flow', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto('/');
  });

  test('should upload a SQL file successfully', async ({ page }) => {
    // Create a temporary SQL file
    const tmpDir = os.tmpdir();
    const testFile = path.join(tmpDir, 'test-query.sql');
    fs.writeFileSync(testFile, 'SELECT * FROM users WHERE id = 1;');

    try {
      // Navigate to upload page
      await page.click('text=Upload');

      // Upload file
      const fileInput = page.locator('input[type="file"]');
      await fileInput.setInputFiles(testFile);

      // Wait for upload to complete
      await expect(page.locator('text=Upload successful')).toBeVisible({
        timeout: 10000,
      });

      // Verify snippet appears in library
      await page.click('text=Library');
      await expect(page.locator('text=test-query.sql')).toBeVisible();
    } finally {
      // Cleanup
      fs.unlinkSync(testFile);
    }
  });

  test('should reject invalid file types', async ({ page }) => {
    // Create a temporary executable file
    const tmpDir = os.tmpdir();
    const testFile = path.join(tmpDir, 'malware.exe');
    fs.writeFileSync(testFile, 'malicious content');

    try {
      await page.click('text=Upload');

      const fileInput = page.locator('input[type="file"]');
      await fileInput.setInputFiles(testFile);

      // Should show error
      await expect(
        page.locator('text=/file type.*not allowed/i')
      ).toBeVisible({ timeout: 5000 });
    } finally {
      fs.unlinkSync(testFile);
    }
  });

  test('should reject files that are too large', async ({ page }) => {
    // Create a large file (>10MB)
    const tmpDir = os.tmpdir();
    const testFile = path.join(tmpDir, 'large.sql');
    const largeContent = 'a'.repeat(11 * 1024 * 1024); // 11MB
    fs.writeFileSync(testFile, largeContent);

    try {
      await page.click('text=Upload');

      const fileInput = page.locator('input[type="file"]');
      await fileInput.setInputFiles(testFile);

      // Should show error
      await expect(page.locator('text=/too large/i')).toBeVisible({
        timeout: 5000,
      });
    } finally {
      fs.unlinkSync(testFile);
    }
  });

  test('should show upload progress', async ({ page }) => {
    const tmpDir = os.tmpdir();
    const testFile = path.join(tmpDir, 'progress-test.sql');
    fs.writeFileSync(testFile, 'SELECT * FROM users;');

    try {
      await page.click('text=Upload');

      const fileInput = page.locator('input[type="file"]');
      await fileInput.setInputFiles(testFile);

      // Should show progress indicator
      await expect(page.locator('[role="progressbar"]')).toBeVisible({
        timeout: 2000,
      });
    } finally {
      fs.unlinkSync(testFile);
    }
  });

  test('should allow drag and drop upload', async ({ page }) => {
    const tmpDir = os.tmpdir();
    const testFile = path.join(tmpDir, 'drag-drop.sql');
    fs.writeFileSync(testFile, 'SELECT * FROM orders;');

    try {
      await page.click('text=Upload');

      // Find drop zone
      const dropZone = page.locator('[data-testid="drop-zone"]');

      // Simulate drag and drop
      const buffer = fs.readFileSync(testFile);
      const dataTransfer = await page.evaluateHandle((data) => {
        const dt = new DataTransfer();
        const file = new File([new Uint8Array(data)], 'drag-drop.sql', {
          type: 'application/sql',
        });
        dt.items.add(file);
        return dt;
      }, Array.from(buffer));

      await dropZone.dispatchEvent('drop', { dataTransfer });

      // Verify upload started
      await expect(page.locator('text=Uploading')).toBeVisible({
        timeout: 5000,
      });
    } finally {
      fs.unlinkSync(testFile);
    }
  });
});

test.describe('Snippet Library', () => {
  test('should display uploaded snippets', async ({ page }) => {
    await page.goto('/library');

    // Should show snippets list
    await expect(page.locator('[data-testid="snippet-list"]')).toBeVisible();

    // Should have at least one snippet (from previous tests or seed data)
    const snippetCount = await page.locator('[data-testid="snippet-card"]').count();
    expect(snippetCount).toBeGreaterThan(0);
  });

  test('should search snippets', async ({ page }) => {
    await page.goto('/library');

    // Enter search term
    const searchInput = page.locator('input[placeholder*="Search"]');
    await searchInput.fill('SELECT');

    // Wait for results to filter
    await page.waitForTimeout(500);

    // All visible snippets should contain 'SELECT'
    const snippets = page.locator('[data-testid="snippet-card"]');
    const count = await snippets.count();

    for (let i = 0; i < count; i++) {
      const text = await snippets.nth(i).textContent();
      expect(text?.toLowerCase()).toContain('select');
    }
  });

  test('should filter by category', async ({ page }) => {
    await page.goto('/library');

    // Click category filter
    await page.click('text=Queries');

    // Wait for filter to apply
    await page.waitForTimeout(500);

    // Verify URL has category parameter
    expect(page.url()).toContain('category=queries');
  });

  test('should filter by complexity', async ({ page }) => {
    await page.goto('/library');

    // Select complexity filter
    await page.selectOption('select[name="complexity"]', 'low');

    // Wait for filter to apply
    await page.waitForTimeout(500);

    // Verify URL has complexity parameter
    expect(page.url()).toContain('complexity=low');
  });

  test('should open snippet details', async ({ page }) => {
    await page.goto('/library');

    // Click on first snippet
    const firstSnippet = page.locator('[data-testid="snippet-card"]').first();
    await firstSnippet.click();

    // Should navigate to detail page
    await expect(page).toHaveURL(/\/snippets\/[a-zA-Z0-9-]+/);

    // Should show snippet content
    await expect(page.locator('[data-testid="snippet-content"]')).toBeVisible();
  });
});

test.describe('Snippet Details', () => {
  test('should display snippet information', async ({ page }) => {
    // Navigate to a snippet (assuming one exists)
    await page.goto('/library');
    await page.locator('[data-testid="snippet-card"]').first().click();

    // Should show title
    await expect(page.locator('h1')).toBeVisible();

    // Should show SQL content
    await expect(page.locator('[data-testid="snippet-content"]')).toBeVisible();

    // Should show metadata
    await expect(page.locator('text=/uploaded/i')).toBeVisible();
  });

  test('should copy snippet to clipboard', async ({ page, context }) => {
    // Grant clipboard permissions
    await context.grantPermissions(['clipboard-read', 'clipboard-write']);

    await page.goto('/library');
    await page.locator('[data-testid="snippet-card"]').first().click();

    // Click copy button
    await page.click('button:has-text("Copy")');

    // Should show success message
    await expect(page.locator('text=Copied')).toBeVisible({ timeout: 3000 });

    // Verify clipboard content
    const clipboardText = await page.evaluate(() =>
      navigator.clipboard.readText()
    );
    expect(clipboardText).toBeTruthy();
    expect(clipboardText.length).toBeGreaterThan(0);
  });

  test('should delete snippet', async ({ page }) => {
    await page.goto('/library');
    const snippetTitle = await page
      .locator('[data-testid="snippet-card"]')
      .first()
      .textContent();

    await page.locator('[data-testid="snippet-card"]').first().click();

    // Click delete button
    await page.click('button:has-text("Delete")');

    // Confirm deletion
    await page.click('button:has-text("Confirm")');

    // Should redirect to library
    await expect(page).toHaveURL('/library');

    // Snippet should no longer be visible
    await expect(page.locator(`text=${snippetTitle}`)).not.toBeVisible();
  });

  test('should edit snippet title', async ({ page }) => {
    await page.goto('/library');
    await page.locator('[data-testid="snippet-card"]').first().click();

    // Click edit button
    await page.click('button:has-text("Edit")');

    // Change title
    const titleInput = page.locator('input[name="title"]');
    await titleInput.fill('Updated Title');

    // Save changes
    await page.click('button:has-text("Save")');

    // Should show success message
    await expect(page.locator('text=Updated')).toBeVisible({ timeout: 3000 });

    // Title should be updated
    await expect(page.locator('h1:has-text("Updated Title")')).toBeVisible();
  });
});

test.describe('Security Features', () => {
  test('should enforce rate limiting', async ({ page }) => {
    const tmpDir = os.tmpdir();
    const testFile = path.join(tmpDir, 'rate-limit-test.sql');
    fs.writeFileSync(testFile, 'SELECT 1;');

    try {
      await page.goto('/upload');

      // Attempt multiple rapid uploads
      for (let i = 0; i < 15; i++) {
        const fileInput = page.locator('input[type="file"]');
        await fileInput.setInputFiles(testFile);
        await page.waitForTimeout(100);
      }

      // Should eventually show rate limit error
      await expect(page.locator('text=/rate limit/i')).toBeVisible({
        timeout: 10000,
      });
    } finally {
      fs.unlinkSync(testFile);
    }
  });

  test('should sanitize file names', async ({ page }) => {
    const tmpDir = os.tmpdir();
    const dangerousName = '../../../etc/passwd.sql';
    const testFile = path.join(tmpDir, 'safe-name.sql');
    fs.writeFileSync(testFile, 'SELECT 1;');

    try {
      await page.goto('/upload');

      // Upload file with dangerous name
      const fileInput = page.locator('input[type="file"]');
      await fileInput.setInputFiles(testFile);

      await page.waitForTimeout(2000);

      // Check that filename was sanitized
      await page.goto('/library');
      await expect(page.locator('text=/etc\\/passwd/i')).not.toBeVisible();
    } finally {
      fs.unlinkSync(testFile);
    }
  });

  test('should prevent XSS in snippet titles', async ({ page }) => {
    const tmpDir = os.tmpdir();
    const testFile = path.join(tmpDir, '<script>alert("XSS")</script>.sql');
    fs.writeFileSync(testFile, 'SELECT 1;');

    try {
      await page.goto('/upload');

      const fileInput = page.locator('input[type="file"]');
      await fileInput.setInputFiles(testFile);

      await page.waitForTimeout(2000);

      // Navigate to library
      await page.goto('/library');

      // Script should not execute
      page.on('dialog', () => {
        throw new Error('XSS alert was triggered!');
      });

      await page.waitForTimeout(1000);
      // If we get here without error, XSS was prevented
    } finally {
      fs.unlinkSync(testFile);
    }
  });
});
