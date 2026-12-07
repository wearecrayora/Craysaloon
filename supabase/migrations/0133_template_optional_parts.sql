-- 0133: a message never reads with a hole in it.
--
-- 0131 gave the customer messages more to say (the service, the stylist, the
-- balance, the date), and a renderer that drops any {{value}} it cannot fill.
-- Dropping the value is not enough: "Your wallet now has ✨" and "visit at
-- Bare Salon on at with our team" are what a missing balance or a missing time
-- left behind. A value can be missing for honest reasons - a customer with no
-- last visit yet, a receipt rendered before the wallet row exists, a booking
-- the owner deleted.
--
-- So a template may now mark a part as OPTIONAL with [[ ... ]]: the part is
-- shown only when every {{value}} inside it has one, and is dropped whole
-- otherwise. "Balance: ₹1,200" or nothing; never "Balance: ".
--
-- The defaults are rewritten so that every value outside [[ ]] always has one
-- (the name falls back to "there"/"ji", the service to "visit", the stylist to
-- "our team"), and the message for a booking keeps {{when}} - the value
-- callers and WhatsApp template mappings (0108) already pass.
--
-- The referral message no longer says "your friend finished their first
-- visit": it goes to BOTH people (0071), and the friend is the one who did.

-- ---------------------------------------------------------------------------
-- 1. The renderer resolves [[ ]] before it fills anything in.
-- ---------------------------------------------------------------------------
-- Resolved against the VALUES, not the rendered text, so a customer whose name
-- contains brackets cannot make a part appear or vanish.
do $patch$
declare
  v_def text := pg_get_functiondef(
    'app.render_template(uuid,text,text,public.message_channel,jsonb)'::regprocedure);
  v_new text;
begin
  v_new := replace(v_def,
    $old$  v_lang     text := $old$,
    $new$  v_seg      text;
  v_lang     text := $new$);
  v_new := replace(v_new,
    $old$  for v_key, v_val in select key, value #>> '{}' from jsonb_each(v_params)$old$,
    $new$  -- Optional parts (0133): kept only when every value in them has one.
  for v_seg in select m[1] from regexp_matches(v_body, '\[\[([^\[\]]*)\]\]', 'g') m
  loop
    if exists (select 1 from regexp_matches(v_seg, '\{\{([a-z_]+)\}\}', 'g') p
                where coalesce(v_params ->> p[1], '') = '') then
      v_body := replace(v_body, '[[' || v_seg || ']]', '');
    else
      v_body := replace(v_body, '[[' || v_seg || ']]', v_seg);
    end if;
  end loop;

  for v_key, v_val in select key, value #>> '{}' from jsonb_each(v_params)$new$);
  if v_new = v_def or strpos(v_new, 'v_seg      text;') = 0 then
    raise exception '0133: render_template moved - optional parts were not added';
  end if;
  execute v_new;
end;
$patch$;

-- ---------------------------------------------------------------------------
-- 2. An owner's own words may use [[ ]] too - one level, every part closed.
-- ---------------------------------------------------------------------------
do $patch$
declare
  v_def text := pg_get_functiondef('public.set_message_template(text,text,text)'::regprocedure);
  v_new text;
begin
  v_new := replace(v_def,
    $old$    select string_agg(distinct m[1], ', ') into v_bad$old$,
    $new$    -- Optional parts (0133): one level deep, each one closed.
    if regexp_replace(v_body, '\[\[[^\[\]]*\]\]', '', 'g') ~ '(\[\[|\]\])' then
      return jsonb_build_object('ok', false, 'reason', 'bad_optional_part');
    end if;
    select string_agg(distinct m[1], ', ') into v_bad$new$);
  if v_new = v_def then
    raise exception '0133: set_message_template moved - optional parts are not validated';
  end if;
  execute v_new;
end;
$patch$;

-- ---------------------------------------------------------------------------
-- 3. The defaults, with the parts that can be missing marked.
-- ---------------------------------------------------------------------------
select app.set_default_template(k, l, b) from (values
  -- Blueprint: service-due reminder
  ('service_due', 'en', '✂️ {{name}}, time for a fresh look![[ Your last {{service}} was on {{last_visit}}.]] Book your next slot at {{salon}} in a tap 💇'),
  ('service_due', 'hi_Latn', '✂️ {{name}}, baal set karwa lijiye![[ Aapki pichhli {{service}} {{last_visit}} ko hui thi.]] {{salon}} mein agla slot ek tap mein book karein 💇'),
  ('service_due', 'hi', '✂️ {{name}}, नए लुक का समय![[ आपकी पिछली {{service}} {{last_visit}} को हुई थी।]] {{salon}} में अगला स्लॉट एक टैप में बुक करें 💇'),
  -- Blueprint: wallet receipt
  ('wallet_receipt', 'en', '💰 {{amount}}{{bonus_note}} added to your {{salon}} wallet![[ Balance: {{balance}}]] ✨'),
  ('wallet_receipt', 'hi_Latn', '💰 {{amount}}{{bonus_note}} aapke {{salon}} wallet mein jud gaye![[ Balance: {{balance}}]] ✨'),
  ('wallet_receipt', 'hi', '💰 {{amount}}{{bonus_note}} आपके {{salon}} वॉलेट में जुड़ गए![[ बैलेंस: {{balance}}]] ✨'),
  -- Blueprint: booking confirmation
  ('booking_confirmed', 'en', '✅ You''re booked, {{name}}! Your {{service}} at {{salon}} is confirmed[[ for {{when}}]] with {{staff}}[[ · Total {{total}}]] 🗓️'),
  ('booking_confirmed', 'hi_Latn', '✅ Booking pakki, {{name}}! {{salon}} mein aapki {{service}}[[ {{when}} ko]], {{staff}} ke saath[[ · Total {{total}}]] 🗓️'),
  ('booking_confirmed', 'hi', '✅ बुकिंग पक्की, {{name}}! {{salon}} में आपकी {{service}}[[ {{when}} को]], {{staff}} के साथ[[ · कुल {{total}}]] 🗓️'),
  -- Blueprint: referral success - to the referrer AND the friend, so it names neither
  ('referral_rewarded', 'en', '🎉 Referral reward! {{reward}} is now in your {{salon}} wallet[[ · Balance {{balance}}]] 💸'),
  ('referral_rewarded', 'hi_Latn', '🎉 Referral reward! {{reward}} aapke {{salon}} wallet mein aa gaye[[ · Balance {{balance}}]] 💸'),
  ('referral_rewarded', 'hi', '🎉 रेफ़रल इनाम! {{reward}} आपके {{salon}} वॉलेट में आ गए[[ · बैलेंस {{balance}}]] 💸'),
  ('visit_completed', 'en', '🧾 All done at {{salon}}, looking great {{name}} ✨ Your bill[[ of {{amount}}]] is ready: pay in the app or at the counter.'),
  ('visit_completed', 'hi_Latn', '🧾 {{salon}} mein service poori hui, {{name}} ✨ Aapka[[ {{amount}} ka]] bill taiyaar hai: app se ya counter par payment karein.'),
  ('visit_completed', 'hi', '🧾 {{salon}} में सर्विस पूरी हुई, {{name}} ✨ आपका[[ {{amount}} का]] बिल तैयार है: ऐप से या काउंटर पर भुगतान करें।'),
  ('wa_booking_reminder', 'en', '⏰ Hi {{name}}, a reminder from {{salon}}: your {{service}} is booked[[ for {{when}}]] with {{staff}}. See you soon ✨'),
  ('wa_booking_reminder', 'hi_Latn', '⏰ {{name}}, {{salon}} se yaad dilaana: aapki {{service}}[[ {{when}} ko]] {{staff}} ke saath booked hai. Jaldi milte hain ✨'),
  ('wa_booking_reminder', 'hi', '⏰ {{name}}, {{salon}} की ओर से याद दिलाना: आपकी {{service}}[[ {{when}} को]] {{staff}} के साथ बुक है। जल्दी मिलते हैं ✨')
) as t(k, l, b);

-- ---------------------------------------------------------------------------
-- 4. The catalogue: the appointment reminder may say {{when}} too.
-- ---------------------------------------------------------------------------
create or replace function app.template_catalogue()
returns table (template_key text, label text, promotional boolean, placeholders text[], whatsapp_only boolean)
language sql
immutable
set search_path = ''
as $$
  values
    ('service_due', 'Service due reminder', true, array['salon','name','customer','service','last_visit'], false),
    ('booking_confirmed', 'Booking confirmation', false, array['salon','name','customer','service','date','time','when','staff','total'], false),
    ('wallet_receipt', 'Wallet top-up receipt', false, array['salon','name','customer','amount','bonus','bonus_note','balance'], false),
    ('referral_rewarded', 'Referral reward', false, array['salon','name','customer','reward','balance'], false),
    ('birthday_offer', 'Birthday wish', true, array['salon','name','customer','gift'], false),
    ('win_back', 'We miss you', true, array['salon','name','customer','gift','last_visit'], false),
    ('rate_visit', 'Rate your visit', false, array['salon','name','customer'], false),
    ('visit_completed', 'Bill ready', false, array['salon','name','customer','amount'], false),
    ('wa_thank_you', 'Thank you (WhatsApp)', false, array['salon','name','customer','service'], true),
    ('wa_wallet_balance', 'Wallet balance (WhatsApp)', true, array['salon','name','customer','balance'], true),
    ('wa_booking_reminder', 'Appointment reminder (WhatsApp)', false, array['salon','name','customer','service','date','time','when','staff'], true)
$$;
revoke all on function app.template_catalogue() from public, anon, authenticated;
