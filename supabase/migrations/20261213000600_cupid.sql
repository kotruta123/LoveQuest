-- The Edge Function validates a Supabase access token and passes its authenticated
-- subject here. No client can set their quota, identity or subscription status.
begin;
create table hugshuffle_private.cupid_month (
  period date primary key,
  reserved_cents integer not null default 0 check(reserved_cents >= 0),
  calls integer not null default 0 check(calls >= 0)
);
create table hugshuffle_private.cupid_usage (
  subject uuid references auth.users(id) on delete cascade,
  period date not null,
  calls integer not null check(calls > 0),
  last_call timestamptz not null,
  primary key(subject,period)
);
alter table hugshuffle_private.cupid_month enable row level security;
alter table hugshuffle_private.cupid_usage enable row level security;
revoke all on hugshuffle_private.cupid_month, hugshuffle_private.cupid_usage
 from public, anon, authenticated;

-- Reserve a conservative cost ceiling before every request, including failed
-- attempts. Serializing on the current month avoids concurrent overspending.
create function public.reserve_cupid(
  account_id uuid, free_limit int, plus_limit int, budget_cents int, cost_cents int
) returns text language plpgsql security definer set search_path = '' as $$
declare
  month_start date := date_trunc('month', statement_timestamp() at time zone 'UTC')::date;
  allocation int;
  billed int;
  used hugshuffle_private.cupid_usage%rowtype;
begin
  if account_id is null or not coalesce(
    free_limit between 0 and 1000 and plus_limit between free_limit and 1000
    and budget_cents between 1 and 1000000 and cost_cents between 1 and budget_cents,
    false) then return 'disabled'; end if;
  if not exists (select from auth.users where id = account_id) then return 'signed_out'; end if;
  select case when exists (
    select from hugshuffle_private.subscriptions s
    where not s.revoked and s.valid_until > statement_timestamp() and
      (s.purchaser = account_id or exists(
        select from hugshuffle_private.profiles mine join hugshuffle_private.profiles partner
        on partner.couple_id=mine.couple_id
        where mine.user_id=account_id and partner.user_id=s.purchaser
      ))
  ) then plus_limit else free_limit end into allocation;
  if allocation = 0 then return 'unavailable'; end if;
  insert into hugshuffle_private.cupid_month(period) values(month_start)
    on conflict do nothing;
  select reserved_cents into billed from hugshuffle_private.cupid_month
   where period=month_start for update;
  if billed + cost_cents > budget_cents then return 'budget'; end if;
  select * into used from hugshuffle_private.cupid_usage
   where subject=account_id and period=month_start;
  if used.calls >= allocation then return 'quota'; end if;
  if used.last_call > statement_timestamp() - interval '30 seconds' then return 'wait'; end if;
  insert into hugshuffle_private.cupid_usage(subject,period,calls,last_call)
    values(account_id,month_start,1,statement_timestamp())
    on conflict(subject,period) do update
    set calls=coalesce(used.calls,0)+1,last_call=statement_timestamp();
  update hugshuffle_private.cupid_month
    set reserved_cents=billed+cost_cents,calls=calls+1 where period=month_start;
  return 'allowed';
end;
$$;
revoke all on function public.reserve_cupid(uuid,int,int,int,int)
  from public, anon, authenticated;
grant execute on function public.reserve_cupid(uuid,int,int,int,int) to service_role;
commit;
