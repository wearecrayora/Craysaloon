import 'server-only';

/**
 * Whether a Razorpay key id and key secret are a working pair, asked of
 * Razorpay itself, BEFORE they are stored (8 Dec 2026). The same check the
 * website runs on an applicant's keys (supabase/functions/_shared/razorpay.ts,
 * checkKeys): it lists at most one order, so it reads nothing that matters and
 * changes nothing.
 *
 * Like the Message Central check, it runs on the value the operator has just
 * typed, for the length of one request. It never reads a stored secret back.
 */
export async function checkRazorpayKeys(
  keyId: string,
  keySecret: string,
): Promise<{ ok: true; live: boolean } | { ok: false; reason: string }> {
  if (!/^rzp_(live|test)_[A-Za-z0-9]+$/.test(keyId)) {
    return { ok: false, reason: 'The Key ID should start with rzp_live_ or rzp_test_.' };
  }
  let response: Response;
  try {
    response = await fetch('https://api.razorpay.com/v1/orders?count=1', {
      headers: { Authorization: `Basic ${btoa(`${keyId}:${keySecret}`)}` },
      signal: AbortSignal.timeout(15000),
      cache: 'no-store',
    });
  } catch {
    return { ok: false, reason: 'Razorpay could not be reached. Try again in a minute.' };
  }
  // Drain the body; it is never logged or returned.
  await response.body?.cancel();
  if (response.ok) return { ok: true, live: keyId.startsWith('rzp_live_') };
  if (response.status === 401 || response.status === 403) {
    return { ok: false, reason: 'Razorpay refused this Key ID and key secret. Check that both come from the same account and mode.' };
  }
  return { ok: false, reason: `Razorpay answered ${response.status}. Try again in a minute.` };
}
