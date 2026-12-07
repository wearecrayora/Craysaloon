-- 0137: an unfinished application does not live for ever (DPDP s.8(7), s.12)
--
-- The website keeps an owner's application as an account (0124). Until now
-- nothing ever removed one that was abandoned: a name, email, mobile, address,
-- GSTIN, bank account and a Razorpay key could sit here indefinitely for a
-- salon that never paid. COMPLIANCE §4A listed it as the open gap.
--
-- Two ways out, one definition of "erase":
--
--   * The owner deletes it, from their account page (public.signup_delete).
--     Withdrawal as easy as giving: the same browser that filled the form
--     empties it, with no email to Crayora.
--   * Nobody touches it for 90 days: the daily schedule erases it
--     (app.purge_abandoned_applications, scripts/db/schedule.sql).
--
-- Only an UNPAID application can be erased. Once Razorpay has confirmed a
-- payment, the application is a customer record behind an invoice and a salon;
-- leaving is offboarding (0089), with the financial books kept, never this.

-- ---------------------------------------------------------------------------
-- 1. The one erase
-- ---------------------------------------------------------------------------

create or replace function app.application_erase(p_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.salon_applications%rowtype;
begin
  select * into v_app from public.salon_applications where id = p_id for update;
  if v_app.id is null then
    return false;
  end if;

  -- Paid, or a salon exists: never through here.
  if v_app.status in ('paid', 'provisioned')
     or v_app.razorpay_payment_id is not null
     or v_app.provisioned_salon_id is not null then
    return false;
  end if;

  -- The salon's own Razorpay secret, entered on the website (0124).
  if v_app.gateway_vault_id is not null then
    delete from vault.secrets where id = v_app.gateway_vault_id;
  end if;

  -- The bank account (0131). Its foreign key is ON DELETE SET NULL, and a row
  -- with neither an application nor a salon breaks its own CHECK - and would
  -- leave an account number naming nobody. It goes first, explicitly.
  delete from public.salon_bank_accounts
   where application_id = p_id and salon_id is null;

  -- Crayora's emails about it: the queued reminders, and the lead notes to
  -- operators that carry the owner's phone.
  delete from public.platform_emails where application_id = p_id;

  -- Any code still in flight for this number.
  delete from public.signup_otp_challenges where phone_hash = v_app.phone_hash;

  delete from public.salon_applications where id = p_id;
  return true;
end;
$$;

revoke all on function app.application_erase(uuid) from public, anon, authenticated;

comment on function app.application_erase(uuid) is
  'Erases an UNPAID website application and everything that names its owner: the row, its Vault key, its bank account, its emails and OTP challenges (0137). Refuses a paid or provisioned one - that is offboarding (0089).';

-- ---------------------------------------------------------------------------
-- 2. The owner deletes their own
-- ---------------------------------------------------------------------------

create or replace function public.signup_delete(p_id uuid, p_token_hash bytea)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
begin
  if v_app.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if v_app.status in ('paid', 'provisioned') or v_app.razorpay_payment_id is not null then
    return jsonb_build_object('ok', false, 'reason', 'paid');
  end if;
  if not app.application_erase(v_app.id) then
    return jsonb_build_object('ok', false, 'reason', 'paid');
  end if;
  return jsonb_build_object('ok', true);
end;
$$;

revoke all on function public.signup_delete(uuid, bytea) from public, anon, authenticated;
grant execute on function public.signup_delete(uuid, bytea) to service_role;

comment on function public.signup_delete(uuid, bytea) is
  'The owner deletes their unfinished application from /account (0137). Only the browser holding the token; only before payment.';

-- ---------------------------------------------------------------------------
-- 3. The schedule's half
-- ---------------------------------------------------------------------------

create or replace function app.purge_abandoned_applications()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id      uuid;
  v_apps    int := 0;
  v_codes   int;
begin
  -- 90 days with no sign of the owner: no login, no save, no read of the
  -- account page (each of which moves last_active_at).
  for v_id in
    select id from public.salon_applications
     where status in ('draft', 'payment_pending')
       and razorpay_payment_id is null
       and provisioned_salon_id is null
       and last_active_at < now() - interval '90 days'
  loop
    if app.application_erase(v_id) then
      v_apps := v_apps + 1;
    end if;
  end loop;

  -- A code lives ten minutes; a day is ample for the rate limits to have
  -- counted it.
  delete from public.signup_otp_challenges where created_at < now() - interval '1 day';
  get diagnostics v_codes = row_count;

  return jsonb_build_object('applications', v_apps, 'otp_challenges', v_codes);
end;
$$;

revoke all on function app.purge_abandoned_applications() from public, anon, authenticated;

comment on function app.purge_abandoned_applications() is
  'Daily (scripts/db/schedule.sql, cray-retention): erases unpaid applications idle for 90 days and OTP challenges older than a day (0137).';
