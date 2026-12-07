-- 0130: the join site on Crayora's domain (7 Dec 2026).
--
-- craysalon.app was bought, and the join Worker now also answers on
-- join.craysalon.app. The banner upload returns a URL on whichever address it
-- was called on (join/src/worker.ts), and the app now calls the domain - so a
-- banner image may live on either address. Both are the same Worker and the
-- same craysalon-brand bucket. Nothing else changes: still only THIS salon's
-- folder, still content-addressed, still nothing from anywhere else.

create or replace function app.banner_url_ok(p_salon uuid, p_url text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select p_url ~ ('^https://(join\.craysalon\.app|craysalon-join\.crayoratech\.workers\.dev)/brand/banners/'
                  || p_salon::text || '/[0-9a-f]{64}\.(jpg|png|webp)$')
$$;
