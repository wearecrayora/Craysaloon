-- 0136: the owner sees the renewal payment link Crayora sent (0131).
--
-- The owner's panel glows red or yellow when the subscription is due. A
-- reminder is only useful with the way to act on it, so my_salon_billing now
-- also returns the open payment link - the newest one Razorpay accepted that
-- has not expired - to the owner and manager. A stylist still sees only
-- whether the app is read-only, as before (0087): what the salon pays is not
-- their business.
--
-- Read-only, same tenant, same roles as before. Nothing new is writable.

create or replace function public.my_salon_billing()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
  v_role  text := app.current_app_role();
  v_out   jsonb;
begin
  if v_salon is null or v_role not in ('owner', 'manager', 'staff') then
    raise exception 'my_salon_billing: salon staff only' using errcode = '42501';
  end if;

  v_out := app.billing_dates(v_salon)
           || jsonb_build_object('read_only', not app.salon_writable(v_salon));

  -- What the salon pays is the owner's business, not the stylist's.
  if v_role in ('owner', 'manager') then
    v_out := v_out || (
      select jsonb_build_object('plan', s.plan, 'monthly_price_paise', s.monthly_price_paise)
        from public.subscriptions s where s.salon_id = v_salon);
    v_out := v_out || coalesce((
      select jsonb_build_object('pay_url', l.short_url, 'pay_amount_paise', l.amount_paise,
                                'pay_expires_at', l.expire_by)
        from public.subscription_payment_links l
       where l.salon_id = v_salon
         and l.status = 'created'
         and l.short_url is not null
         and (l.expire_by is null or l.expire_by > now())
       order by l.created_at desc
       limit 1), '{}'::jsonb);
  end if;

  return coalesce(v_out, jsonb_build_object('state', 'unbilled', 'read_only', false));
end;
$$;
revoke all on function public.my_salon_billing() from public, anon;
grant execute on function public.my_salon_billing() to authenticated;
