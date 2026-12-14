-- Disposable database only. Includes deliberate test fixtures.
begin;
do $$
declare
  a uuid := gen_random_uuid();
  b uuid := gen_random_uuid();
  month_start date := date_trunc('month', statement_timestamp() at time zone 'UTC')::date;
begin
  if has_function_privilege('authenticated','public.reserve_cupid(uuid,int,int,int,int)','execute')
    or has_function_privilege('anon','public.reserve_cupid(uuid,int,int,int,int)','execute')
    or not has_function_privilege('service_role','public.reserve_cupid(uuid,int,int,int,int)','execute')
    then raise exception 'Cupid RPC grant violation'; end if;
  insert into auth.users(id) values(a),(b);
  delete from hugshuffle_private.cupid_month where period=month_start;
  if public.reserve_cupid(a,0,10,6,1)<>'unavailable' then raise exception 'premium gate'; end if;
  if public.reserve_cupid(a,1,10,null,1)<>'disabled' then raise exception 'must fail closed'; end if;
  if public.reserve_cupid(a,1,10,6,2)<>'allowed' then raise exception 'free access'; end if;
  if public.reserve_cupid(a,1,10,6,2)<>'quota' then raise exception 'user cap'; end if;
  if public.reserve_cupid(a,2,10,6,2)<>'wait' then raise exception 'user cooldown'; end if;
  perform public.record_subscription('web','cupid-test-'||b::text,b,now()+interval '1 day',false,now());
  if public.reserve_cupid(b,0,10,6,3)<>'allowed' then raise exception 'premium access'; end if;
  if public.reserve_cupid(b,0,10,6,2)<>'budget' then raise exception 'global cap'; end if;
  if not exists(select from hugshuffle_private.cupid_month
    where period=month_start and reserved_cents=5 and calls=2)
    then raise exception 'aggregate usage'; end if;
  delete from auth.users where id in (a,b);
  if exists(select from hugshuffle_private.cupid_usage where subject in(a,b))
    then raise exception 'delete usage'; end if;
end;
$$;
rollback;
