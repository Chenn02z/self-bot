-- ingest_one: recognise RMB and ringgit as Wallet shows them for Revolut/YouTrip
-- ("CN¥70.00", "¥70", "RMB 70", "RM70.60", "RM 70.60"). Also normalises p_currency ("RMB" -> CNY).
create or replace function public.ingest_one(
  p_key text, p_amount text, p_merchant text, p_source text, p_currency text default null
) returns int
language sql security definer set search_path = '' as $$
  select public.ingest_transactions(p_key, jsonb_build_array(jsonb_build_object(
    'occurred_at', now(),
    'amount', nullif(regexp_replace(p_amount, '[^0-9.]', '', 'g'), '')::numeric,
    'currency', coalesce(case
      when u ~ 'JP¥' then 'JPY'
      when u ~ '(RMB|¥|￥|元)' then 'CNY'  -- ponytail: bare ¥ assumed RMB; JPY only when shown as JP¥
      when u ~ 'RM' then 'MYR'
      else substring(u from '[A-Z]{3}')
    end, 'SGD'),
    'direction', 'out',
    'merchant_raw', p_merchant,
    'source', p_source
  )))
  from (select upper(coalesce(nullif(trim(p_currency), ''), p_amount)) as u) c
$$;
revoke execute on function public.ingest_one from public;
grant execute on function public.ingest_one to anon, authenticated;
