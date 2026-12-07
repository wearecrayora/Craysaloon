-- 0135: Crayora's invoice is issued BEFORE it is read.
--
-- 0132's trigger read the invoice as
--   select * into v_inv from crayora_invoices where id = app.issue_crayora_invoice(new.id)
-- A function in a WHERE clause runs once per row scanned - and on an empty
-- table there is no row to scan, so the very first invoice was never issued,
-- and the owner was emailed an invoice with no number (found by the
-- client-records gate). Issue it into a variable, then read it.

do $patch$
declare
  v_def text := pg_get_functiondef('app.subscription_payment_mail()'::regprocedure);
  v_new text;
begin
  v_new := replace(v_def,
    $old$select * into v_inv from public.crayora_invoices where id = app.issue_crayora_invoice(new.id);$old$,
    $new$v_id := app.issue_crayora_invoice(new.id);
  select * into v_inv from public.crayora_invoices where id = v_id;$new$);
  v_new := replace(v_new, $old$  v_first boolean;$old$, $new$  v_first boolean;
  v_id    uuid;$new$);
  if v_new = v_def or strpos(v_new, 'v_id    uuid;') = 0 then
    raise exception '0135: subscription_payment_mail moved - the invoice is still issued inside a WHERE';
  end if;
  execute v_new;
end;
$patch$;

-- Payments recorded since 0132 went in without their invoice: issue them now,
-- in the order they were paid. (Their emails already went, without a number;
-- the console shows every invoice and can resend it.)
select app.issue_crayora_invoice(p.id)
  from public.subscription_payments p
 where p.amount_paise > 0 and p.reverses_id is null
   and p.created_at >= '2026-12-07 00:00:00+05:30'  -- 0132 went live that day
   and not exists (select 1 from public.crayora_invoices i where i.subscription_payment_id = p.id)
 order by p.created_at, p.id;
