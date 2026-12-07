-- 0134: whether a WhatsApp message is promotional is the catalogue's call,
-- not the caller's.
--
-- log_customer_message (0131) took p_promotional from the panel. A panel - or
-- anyone with a manager's session and a REST client - could then send the
-- birthday offer, marked "not promotional", to a customer who agreed only to
-- service messages. For every message in the catalogue the catalogue now
-- decides; the caller's flag counts only for free text the owner wrote
-- themselves, and an unflagged one is treated as promotional, the stricter
-- reading.

do $patch$
declare
  v_def text := pg_get_functiondef('public.log_customer_message(uuid,text,boolean)'::regprocedure);
  v_new text;
begin
  v_new := replace(v_def,
    -- One line as the anchor: 0131 was written with CRLF line endings.
    $old$v_reach := app.customer_reach(v_salon, p_customer);$old$,
    $new$v_reach := app.customer_reach(v_salon, p_customer);
  -- 0134: a known message's kind comes from the catalogue, never the caller.
  select coalesce(c.promotional, p_promotional) into p_promotional
    from (select 1) one
    left join app.template_catalogue() c on c.template_key = p_template;$new$);
  if v_new = v_def then
    raise exception '0134: log_customer_message moved - consent still trusts the caller';
  end if;
  execute v_new;
end;
$patch$;
