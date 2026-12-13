import { describe, expect, it } from 'vitest';
import { TOTP_MAX_AGE_SECONDS, totpIsStale } from './mfa-age';

const NOW = 1_800_000_000;

describe('totpIsStale', () => {
  it('accepts a code entered within 12 hours', () => {
    expect(totpIsStale([{ method: 'password', timestamp: NOW - 99_999 }, { method: 'totp', timestamp: NOW - 60 }], NOW)).toBe(false);
    expect(totpIsStale([{ method: 'totp', timestamp: NOW - TOTP_MAX_AGE_SECONDS }], NOW)).toBe(false);
  });

  it('asks again once the last code is older than 12 hours', () => {
    expect(totpIsStale([{ method: 'totp', timestamp: NOW - TOTP_MAX_AGE_SECONDS - 1 }], NOW)).toBe(true);
    // The real case: a session verified on 13 Oct, still aal2 on 13 Dec.
    expect(totpIsStale([{ method: 'totp', timestamp: NOW - 61 * 86_400 }], NOW)).toBe(true);
  });

  it('uses the latest code when there are several', () => {
    expect(totpIsStale([{ method: 'totp', timestamp: NOW - 90_000 }, { method: 'totp', timestamp: NOW - 10 }], NOW)).toBe(false);
  });

  it('fails closed with no timed TOTP entry', () => {
    expect(totpIsStale(undefined, NOW)).toBe(true);
    expect(totpIsStale([], NOW)).toBe(true);
    expect(totpIsStale([{ method: 'password', timestamp: NOW }], NOW)).toBe(true);
    expect(totpIsStale(['totp'], NOW)).toBe(true);
  });
});
