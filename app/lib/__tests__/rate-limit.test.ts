import { describe, it, expect, beforeEach, vi } from 'vitest';
import { rateLimit, RateLimitConfig } from '../rate-limit';

describe('Rate Limiting', () => {
  beforeEach(() => {
    vi.useFakeTimers();
  });

  afterEach(() => {
    vi.useRealTimers();
  });

  describe('rateLimit', () => {
    it('should allow requests within limit', async () => {
      const limiter = rateLimit({
        interval: 60000, // 1 minute
        uniqueTokenPerInterval: 500,
      });

      const identifier = 'test-user-1';

      // First request should succeed
      const result1 = await limiter.check(identifier, 10);
      expect(result1.success).toBe(true);
      expect(result1.remaining).toBeLessThanOrEqual(10);

      // Second request should also succeed
      const result2 = await limiter.check(identifier, 10);
      expect(result2.success).toBe(true);
    });

    it('should block requests exceeding limit', async () => {
      const limiter = rateLimit({
        interval: 60000,
        uniqueTokenPerInterval: 500,
      });

      const identifier = 'test-user-2';
      const limit = 5;

      // Make requests up to the limit
      for (let i = 0; i < limit; i++) {
        const result = await limiter.check(identifier, limit);
        expect(result.success).toBe(true);
      }

      // Next request should be blocked
      const blockedResult = await limiter.check(identifier, limit);
      expect(blockedResult.success).toBe(false);
      expect(blockedResult.remaining).toBe(0);
    });

    it('should reset after time window', async () => {
      const interval = 60000; // 1 minute
      const limiter = rateLimit({
        interval,
        uniqueTokenPerInterval: 500,
      });

      const identifier = 'test-user-3';
      const limit = 5;

      // Exhaust the limit
      for (let i = 0; i < limit; i++) {
        await limiter.check(identifier, limit);
      }

      // Should be blocked
      const blocked = await limiter.check(identifier, limit);
      expect(blocked.success).toBe(false);

      // Advance time past the interval
      vi.advanceTimersByTime(interval + 1000);

      // Should be allowed again
      const allowed = await limiter.check(identifier, limit);
      expect(allowed.success).toBe(true);
    });

    it('should track different identifiers separately', async () => {
      const limiter = rateLimit({
        interval: 60000,
        uniqueTokenPerInterval: 500,
      });

      const user1 = 'user-1';
      const user2 = 'user-2';
      const limit = 3;

      // Exhaust limit for user1
      for (let i = 0; i < limit; i++) {
        await limiter.check(user1, limit);
      }

      // user1 should be blocked
      const user1Blocked = await limiter.check(user1, limit);
      expect(user1Blocked.success).toBe(false);

      // user2 should still be allowed
      const user2Allowed = await limiter.check(user2, limit);
      expect(user2Allowed.success).toBe(true);
    });

    it('should provide accurate remaining count', async () => {
      const limiter = rateLimit({
        interval: 60000,
        uniqueTokenPerInterval: 500,
      });

      const identifier = 'test-user-4';
      const limit = 10;

      const result1 = await limiter.check(identifier, limit);
      expect(result1.remaining).toBe(9);

      const result2 = await limiter.check(identifier, limit);
      expect(result2.remaining).toBe(8);

      const result3 = await limiter.check(identifier, limit);
      expect(result3.remaining).toBe(7);
    });

    it('should handle concurrent requests', async () => {
      const limiter = rateLimit({
        interval: 60000,
        uniqueTokenPerInterval: 500,
      });

      const identifier = 'test-user-5';
      const limit = 5;

      // Make concurrent requests
      const promises = Array(10)
        .fill(null)
        .map(() => limiter.check(identifier, limit));

      const results = await Promise.all(promises);

      // Only 5 should succeed
      const successful = results.filter((r) => r.success);
      const blocked = results.filter((r) => !r.success);

      expect(successful.length).toBe(5);
      expect(blocked.length).toBe(5);
    });
  });

  describe('Rate Limit Configurations', () => {
    it('should support different limits for different endpoints', async () => {
      const uploadLimiter = rateLimit({
        interval: 60000,
        uniqueTokenPerInterval: 500,
      });

      const searchLimiter = rateLimit({
        interval: 60000,
        uniqueTokenPerInterval: 500,
      });

      const identifier = 'test-user-6';

      // Upload endpoint: 5 per minute
      for (let i = 0; i < 5; i++) {
        const result = await uploadLimiter.check(identifier, 5);
        expect(result.success).toBe(true);
      }

      // Should be blocked for uploads
      const uploadBlocked = await uploadLimiter.check(identifier, 5);
      expect(uploadBlocked.success).toBe(false);

      // But search should still work (different limiter)
      const searchAllowed = await searchLimiter.check(identifier, 100);
      expect(searchAllowed.success).toBe(true);
    });

    it('should handle IP-based rate limiting', async () => {
      const limiter = rateLimit({
        interval: 60000,
        uniqueTokenPerInterval: 500,
      });

      const ip1 = '192.168.1.1';
      const ip2 = '192.168.1.2';
      const limit = 3;

      // Exhaust limit for IP1
      for (let i = 0; i < limit; i++) {
        await limiter.check(ip1, limit);
      }

      // IP1 blocked
      const ip1Blocked = await limiter.check(ip1, limit);
      expect(ip1Blocked.success).toBe(false);

      // IP2 still allowed
      const ip2Allowed = await limiter.check(ip2, limit);
      expect(ip2Allowed.success).toBe(true);
    });
  });

  describe('Edge Cases', () => {
    it('should handle very short intervals', async () => {
      const limiter = rateLimit({
        interval: 1000, // 1 second
        uniqueTokenPerInterval: 500,
      });

      const identifier = 'test-user-7';
      const limit = 2;

      // Use up limit
      await limiter.check(identifier, limit);
      await limiter.check(identifier, limit);

      // Should be blocked
      const blocked = await limiter.check(identifier, limit);
      expect(blocked.success).toBe(false);

      // Wait for interval to pass
      vi.advanceTimersByTime(1100);

      // Should be allowed again
      const allowed = await limiter.check(identifier, limit);
      expect(allowed.success).toBe(true);
    });

    it('should handle limit of 1', async () => {
      const limiter = rateLimit({
        interval: 60000,
        uniqueTokenPerInterval: 500,
      });

      const identifier = 'test-user-8';
      const limit = 1;

      // First request succeeds
      const result1 = await limiter.check(identifier, limit);
      expect(result1.success).toBe(true);

      // Second request blocked
      const result2 = await limiter.check(identifier, limit);
      expect(result2.success).toBe(false);
    });

    it('should handle empty identifier', async () => {
      const limiter = rateLimit({
        interval: 60000,
        uniqueTokenPerInterval: 500,
      });

      const result = await limiter.check('', 10);
      expect(result.success).toBe(true);
    });
  });
});
