-- 0122 2Factor sends every OTP, from Crayora's account (ADR-42)
--
-- Decision of 5 Dec 2026. Message Central VerifyNow is replaced by 2Factor.in
-- (AUTOGEN: 2Factor generates, sends and verifies the code - the same shape as
-- ADR-36, so otp_challenges, the decoy, attempt counting and the session mint
-- are unchanged). And there is now ONE sender: Crayora's own 2Factor account,
-- for every salon.
--
-- What that retires:
--
--   * The per-salon OTP account (RULES 7.1.1 for OTPs). A salon no longer
--     needs an OTP account of its own to go live. Self-signup (0123) depends
--     on it: the owner proves their phone before the salon even exists.
--   * The messaging trial (ADR-37, 0032), the grace period and the block
--     (ADR-38, 0033). They existed to push salons onto their own account.
--     Nothing is left to push towards, so no salon is ever blocked by this
--     mechanism again. The columns stay (history); the functions go.
--   * The `message_central` item in "activate anyway"'s skipped list.
--
-- What it does NOT touch: Message Central as a WhatsApp/SMS channel for
-- dispatch (0102). That is switched off with the paid fallback (0108) and is
-- left exactly as it is.
--
-- And the setup fee (decision of 5 Dec 2026: there is none). Activation's
-- commitment check becomes "the first subscription payment is recorded" - a
-- setup fee already paid or waived still counts, so no salon provisioned
-- before today changes state.

-- ---------------------------------------------------------------------------
-- 1. One messaging state for everyone
-- ---------------------------------------------------------------------------

create or replace function app.salon_messaging_state(p_salon uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  -- ADR-42: every salon's OTPs go from Crayora's 2Factor account, by design.
  select 'crayora'::text
$$;

comment on function app.salon_messaging_state(uuid) is
  'Always ''crayora'' since 0122 (ADR-42): one 2Factor account sends every salon''s OTPs. The trial/grace/blocked states of 0032/0033 no longer exist.';

-- Kept as a function because salon_writable, resolve_join_code, start_join and
-- the billing gate all call it; it can no longer be true.
create or replace function app.salon_blocked(p_salon uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select false
$$;

comment on function app.salon_blocked(uuid) is
  'Always false since 0122 (ADR-42): no salon is blocked for want of an OTP account of its own.';

-- ---------------------------------------------------------------------------
-- 2. Retire what only served the per-salon account
-- ---------------------------------------------------------------------------

drop function if exists app_admin.set_messaging_trial(uuid, uuid, integer, text);
drop function if exists app_admin.set_messaging_grace(uuid, uuid, integer, text);
-- The OTP functions no longer read a salon's credential. The generalised
-- reader, salon_provider_secret, stays: Razorpay uses it.
drop function if exists public.otp_salon_sender(uuid);

comment on column public.otp_challenges.sender is
  'Who sent the code. Since 0122 (ADR-42) always ''platform'' - Crayora''s 2Factor account, by design, not a fallback. ''salon'', ''trial'' and ''grace'' are historic Message Central values.';

comment on column public.otp_challenges.verification_id is
  '2Factor''s session id for the AUTOGEN send (ADR-42). Never returned to the client: it is what VERIFY is called with.';

-- ---------------------------------------------------------------------------
-- 3. Activation: the first month paid is the commitment, not a setup fee
-- ---------------------------------------------------------------------------

do $$
declare
  v_def text;
  v_new text;
begin
  select pg_get_functiondef(
           'app_admin.activate_salon(uuid, uuid, text)'::regprocedure) into strict v_def;
  v_new := replace(v_def,
    $x$  -- PRD 14: there is no free trial; the setup fee is the commitment (0087).
  if not exists (select 1 from public.subscriptions s
                  where s.salon_id = p_salon_id
                    and s.setup_fee_status in ('paid', 'waived')) then
    raise exception
      'app_admin: record the setup fee (paid, or waived with a reason) before '
      'activating - there is no free trial';
  end if;$x$,
    $x$  -- PRD 14: there is no free trial and, since 0122, no setup fee. The
  -- first subscription payment is the commitment. A setup fee already paid or
  -- waived (salons from before 5 Dec 2026) still counts.
  if not app.first_payment_made(p_salon_id) then
    raise exception
      'app_admin: record the first subscription payment before activating - '
      'there is no free trial';
  end if;$x$);
  if v_new = v_def then raise exception '0122: activate_salon shape'; end if;
  execute v_new;
end;
$$;

create or replace function app.first_payment_made(p_salon uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.subscription_payments p where p.salon_id = p_salon)
      or exists (select 1 from public.subscriptions s
                  where s.salon_id = p_salon and s.setup_fee_status in ('paid', 'waived'))
$$;

revoke all on function app.first_payment_made(uuid) from public, anon, authenticated;

comment on function app.first_payment_made(uuid) is
  'The commitment activation needs (0122): a subscription payment is recorded, or - for salons from before 5 Dec 2026 - the old setup fee was paid or waived.';

create or replace function app_admin.activate_salon_anyway(
  p_actor_admin_id uuid,
  p_salon_id       uuid,
  p_reason         text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon   record;
  v_skipped text[] := '{}';
begin
  perform app_admin.assert_super_admin(p_actor_admin_id);

  if coalesce(btrim(p_reason), '') = '' then
    raise exception 'app_admin: activating before setup is complete needs a reason - it is the audit entry';
  end if;

  select status, grievance_name, grievance_email, grievance_phone into v_salon
    from public.salons where id = p_salon_id for update;
  if v_salon.status is null then
    raise exception 'app_admin: no salon %', p_salon_id;
  end if;
  if v_salon.status <> 'setup' then
    raise exception 'app_admin: only a salon in setup can be activated (this one is %)', v_salon.status;
  end if;

  if not app.first_payment_made(p_salon_id) then
    v_skipped := array_append(v_skipped, 'first_payment');
  end if;
  if coalesce(btrim(coalesce(v_salon.grievance_name, '')), '') = ''
     or (coalesce(btrim(coalesce(v_salon.grievance_email, '')), '') = ''
         and coalesce(btrim(coalesce(v_salon.grievance_phone, '')), '') = '') then
    v_skipped := array_append(v_skipped, 'privacy_contact');
  end if;
  -- No 'message_central' item since 0122: no salon needs an OTP account.

  update public.salons
     set status       = 'active'::public.salon_status,
         activated_by = p_actor_admin_id,
         activated_at = now(),
         updated_at   = now()
   where id = p_salon_id;

  perform app_admin.audit(
    p_salon_id, p_actor_admin_id, 'salon.activated_anyway', 'salons', p_salon_id::text,
    btrim(p_reason), jsonb_build_object('status', v_salon.status),
    jsonb_build_object('status', 'active', 'skipped', to_jsonb(v_skipped)));

  return jsonb_build_object('ok', true, 'skipped', to_jsonb(v_skipped));
end;
$$;

select app_admin.close_privileges();
