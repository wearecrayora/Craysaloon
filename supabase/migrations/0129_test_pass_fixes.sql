-- 0129: fixes from the click-by-click feature test (7 Dec 2026).
--
-- AN-1  activate_salon let a salon go live with no published branding, no
--       service and no stylist: customers could join a salon with nothing to
--       book. The console lists all three as setup steps. Normal activation
--       now refuses without them; Activate anyway (super-admin, with a reason)
--       still can, and records them as skipped.
-- AN-6  set_whatsapp_template could never save a template: its name pattern
--       '{1,512}' is past PostgreSQL's limit of 255 repetitions, so every
--       call raised "invalid repetition count(s)" - for every valid name.

create or replace function app.salon_setup_gaps(p_salon_id uuid)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select array_remove(array[
    case when not exists (select 1 from public.salon_branding b
                           where b.salon_id = p_salon_id and b.version > 0) then 'branding' end,
    case when not exists (select 1 from public.services s
                           where s.salon_id = p_salon_id and s.active) then 'menu' end,
    case when not exists (select 1 from public.staff t
                           where t.salon_id = p_salon_id and t.active) then 'team' end
  ], null);
$$;

revoke all on function app.salon_setup_gaps(uuid) from public, anon, authenticated;

comment on function app.salon_setup_gaps(uuid) is
  'The setup steps a salon must have before a normal activation: published branding (branding), '
  'an active service (menu) and an active stylist (team). Empty when ready. 0129.';

create or replace function app_admin.activate_salon(p_actor_admin_id uuid, p_salon_id uuid, p_reason text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_status    public.salon_status;
  v_grievance text;
  v_email     text;
  v_phone     text;
  v_gaps      text[];
begin
  perform app_admin.assert_admin(p_actor_admin_id);

  select status, grievance_name, grievance_email, grievance_phone
    into v_status, v_grievance, v_email, v_phone
    from public.salons where id = p_salon_id for update;

  if v_status is null then
    raise exception 'app_admin: no salon %', p_salon_id;
  end if;

  if v_status <> 'setup' then
    raise exception
      'app_admin: only a salon in setup can be activated (this one is %). Use '
      'set_salon_status to move between active, grace and suspended.', v_status;
  end if;

  -- PRD 14: there is no free trial and, since 0122, no setup fee. The
  -- first subscription payment is the commitment. A setup fee already paid or
  -- waived (salons from before 5 Dec 2026) still counts.
  if not app.first_payment_made(p_salon_id) then
    raise exception
      'app_admin: record the first subscription payment before activating - '
      'there is no free trial';
  end if;

  -- DPDP ss.5 and 13: the consent notice must tell a customer who to ask and how
  -- to complain. A salon with no named contact cannot show that notice, and
  -- without the notice its customers' consent is not valid consent (RULES 11.6a).
  if coalesce(btrim(coalesce(v_grievance, '')), '') = ''
     or (coalesce(btrim(coalesce(v_email, '')), '') = ''
         and coalesce(btrim(coalesce(v_phone, '')), '') = '') then
    raise exception
      'app_admin: this salon has no privacy contact. Set one (name + email or '
      'phone) before activating - its customers must be told who answers a '
      'question or a complaint about their data.';
  end if;

  -- 0129: a salon is not switched on with nothing to book or no look of its
  -- own. The console has always listed these as setup steps; until now the
  -- server let a salon go live without them (feature test, 7 Dec 2026).
  v_gaps := app.salon_setup_gaps(p_salon_id);
  if cardinality(v_gaps) > 0 then
    raise exception
      'app_admin: this salon is not ready to switch on - still to do: %. '
      'Finish them, or use Activate anyway with a reason.', array_to_string(v_gaps, ', ');
  end if;

  update public.salons
     set status       = 'active'::public.salon_status,
         activated_by = p_actor_admin_id,
         activated_at = now(),
         updated_at   = now()
   where id = p_salon_id;

  perform app_admin.audit(
    p_salon_id, p_actor_admin_id, 'salon.activated', 'salons', p_salon_id::text,
    p_reason, jsonb_build_object('status', v_status),
    jsonb_build_object('status', 'active'));
end;
$function$;

create or replace function app_admin.activate_salon_anyway(p_actor_admin_id uuid, p_salon_id uuid, p_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
  -- 0129: the setup steps the normal activation now requires.
  v_skipped := v_skipped || app.salon_setup_gaps(p_salon_id);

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
$function$;

create or replace function app_admin.set_whatsapp_template(p_actor_admin_id uuid, p_salon_id uuid, p_template_key text, p_locale text, p_template_name text, p_lang text, p_variables text[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_name    text := nullif(btrim(coalesce(p_template_name, '')), '');
  v_lang    text := nullif(btrim(coalesce(p_lang, '')), '');
  v_allowed text[];
  v_bad     text;
  v_before  jsonb;
begin
  perform app_admin.assert_admin(p_actor_admin_id);

  if p_locale not in ('en', 'hi', 'hi_Latn') then
    raise exception 'app_admin: locale must be en, hi or hi_Latn';
  end if;

  -- The values a template may use are the ones its own push wording uses:
  -- {{salon}} and the notification's params. A variable naming anything else
  -- would send an empty slot to a customer.
  select array_agg(distinct m[1])
    into v_allowed
    from public.message_templates t,
         regexp_matches(t.body, '\{\{([a-z_]+)\}\}', 'g') m
   where t.salon_id is null and t.channel = 'push' and t.template_key = p_template_key;
  if v_allowed is null then
    raise exception 'app_admin: % is not a message this product sends', p_template_key;
  end if;

  select to_jsonb(t) - 'id' - 'created_at' - 'updated_at' into v_before
    from public.message_templates t
   where t.salon_id = p_salon_id and t.template_key = p_template_key
     and t.locale = p_locale and t.channel = 'whatsapp';

  if v_name is null then
    -- Clearing a mapping: that message goes back to SMS for this language.
    delete from public.message_templates
     where salon_id = p_salon_id and template_key = p_template_key
       and locale = p_locale and channel = 'whatsapp';
  else
    if v_name !~ '^[a-z0-9_]+$' or length(v_name) > 512 then
      raise exception 'app_admin: use the template name exactly as Message Central returned it - lower case, digits and _';
    end if;
    if v_lang is null or v_lang !~ '^[a-z]{2,3}(_[A-Z]{2})?$' then
      raise exception 'app_admin: the template language is its WhatsApp code, e.g. en, en_US or hi';
    end if;
    select v into v_bad from unnest(coalesce(p_variables, '{}')) v
     where not (v = any(v_allowed)) limit 1;
    if v_bad is not null then
      raise exception 'app_admin: % is not a value this message has (it has: %)',
        v_bad, array_to_string(v_allowed, ', ');
    end if;

    insert into public.message_templates
      (salon_id, template_key, locale, channel, body, provider_template_id,
       provider_lang, provider_variables)
    values
      (p_salon_id, p_template_key, p_locale, 'whatsapp', null, v_name, v_lang,
       coalesce(p_variables, '{}'))
    on conflict (salon_id, template_key, locale, channel) where salon_id is not null
    do update set provider_template_id = excluded.provider_template_id,
                  provider_lang        = excluded.provider_lang,
                  provider_variables   = excluded.provider_variables,
                  updated_at           = now();
  end if;

  perform app_admin.audit(
    p_salon_id, p_actor_admin_id, 'messaging.whatsapp_template_set', 'message_templates',
    p_template_key || ':' || p_locale, null, v_before,
    case when v_name is null then null
         else jsonb_build_object('template', v_name, 'lang', v_lang,
                                 'variables', to_jsonb(coalesce(p_variables, '{}'))) end);
end;
$function$;

select app_admin.close_privileges();
