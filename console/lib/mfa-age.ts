/**
 * How long one authenticator code is good for. aal2 alone never runs out: the
 * refresh token keeps a session alive indefinitely, and on 13 Dec 2026 a
 * session verified on 13 Oct was still at aal2. So the code is asked for again
 * once the last TOTP use is older than this. Re-verifying on the MFA page
 * refreshes the session's `amr` timestamp; nothing else does.
 */
export const TOTP_MAX_AGE_SECONDS = 12 * 60 * 60;

/** True when no TOTP use is on the session, or the latest is too old. */
export function totpIsStale(
  methods: ReadonlyArray<{ method: string; timestamp: number } | string> | undefined,
  nowSeconds = Math.floor(Date.now() / 1000),
): boolean {
  let last = 0;
  for (const m of methods ?? []) {
    if (typeof m === 'object' && m.method === 'totp' && m.timestamp > last) last = m.timestamp;
  }
  return nowSeconds - last > TOTP_MAX_AGE_SECONDS;
}
