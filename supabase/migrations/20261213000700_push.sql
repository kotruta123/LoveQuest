-- Queue contains only notification routing data. Never copy partner content.
begin;
create table hugshuffle_private.push_devices (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references hugshuffle_private.profiles(user_id) on delete cascade,
  couple_id uuid not null references hugshuffle_private.couples(id) on delete cascade,
  token text not null unique check (length(token) between 32 and 1024),
  zone text not null,
  quiet_from int not null check (quiet_from between 0 and 23),
  quiet_until int not null check (quiet_until between 0 and 23),
  last_push timestamptz,
  expires timestamptz not null default (now()+interval '90 days')
);
create index push_by_pair on hugshuffle_private.push_devices(couple_id,owner_id);
create table hugshuffle_private.push_jobs (
  id uuid primary key default gen_random_uuid(),
  device_id uuid not null references hugshuffle_private.push_devices(id) on delete cascade,
  card_id uuid references hugshuffle_private.postcards(id) on delete cascade,
  available timestamptz not null,
  next_try timestamptz not null,
  lease uuid,
  attempts int not null default 0
);
create index push_due on hugshuffle_private.push_jobs(next_try);
create index push_device on hugshuffle_private.push_jobs(device_id);
create index push_post on hugshuffle_private.push_jobs(card_id);
alter table hugshuffle_private.push_devices enable row level security;
alter table hugshuffle_private.push_jobs enable row level security;
revoke all on hugshuffle_private.push_devices,hugshuffle_private.push_jobs from public,anon,authenticated;

create function public.push_preference(device text, enabled boolean,
 time_zone text default 'UTC', quiet_start int default 22, quiet_end int default 8)
returns void language plpgsql security definer set search_path='' as $$
declare
  u uuid := hugshuffle_private.viewer();
  pair uuid;
begin
  if enabled is not true then
    delete from hugshuffle_private.push_devices where token=device and owner_id=u;
    return;
  end if;
  if device is null or length(device) not between 32 and 1024
     or device !~ '^[A-Za-z0-9_.:-]+$' or time_zone is null
     or not exists(select from pg_catalog.pg_timezone_names where name=time_zone) then
    raise exception 'Invalid device or time zone.';
  end if;
  select couple_id into pair from hugshuffle_private.profiles where user_id=u;
  if pair is null then raise exception 'Connect a partner first.'; end if;
  perform hugshuffle_private.lock_pair(pair);
  delete from hugshuffle_private.push_devices where owner_id=u and (token=device or expires<=now());
  if (select count(*) from hugshuffle_private.push_devices where owner_id=u)>=5 then
    raise exception 'Revoke existing registrations first.';
  end if;
  insert into hugshuffle_private.push_devices(owner_id,couple_id,token,zone,quiet_from,quiet_until)
    values(u,pair,device,time_zone,quiet_start,quiet_end);
end;
$$;

-- A signed-in owner may also opt out everywhere after replacing a lost phone.
create function public.disable_all_push() returns void language sql security definer set search_path='' as $$
  delete from hugshuffle_private.push_devices where owner_id=hugshuffle_private.viewer();
$$;

create function hugshuffle_private.queue_push() returns trigger language plpgsql security definer set search_path='' as $$
declare
  due timestamptz := now();
  card uuid;
begin
  if tg_table_name='postcards' then
    due:=new.delivery;
    card:=new.id;
  end if;
  insert into hugshuffle_private.push_jobs(device_id,card_id,available,next_try)
    select d.id,card,due,due from hugshuffle_private.push_devices d
      where d.couple_id=new.couple_id and d.owner_id<>new.author and d.expires>due;
  return new;
end;
$$;
create trigger notify_postcard after insert on hugshuffle_private.postcards
  for each row execute function hugshuffle_private.queue_push();
create trigger notify_answer after insert on hugshuffle_private.question_answers
  for each row execute function hugshuffle_private.queue_push();

-- Claim workers lock a single device per destination and lease its oldest due
-- job. A second worker skips locked rows. No caller can supply a destination.
create function public.claim_partner_push() returns jsonb language plpgsql security definer set search_path='' as $$
declare
 result jsonb;
begin
  delete from hugshuffle_private.push_devices where expires<=now();
  delete from hugshuffle_private.push_jobs where available<now()-interval '24 hours'
    or (attempts>=4 and next_try<=now());
  with picked as (
    select d.id, d.token, j.id as job
    from hugshuffle_private.push_devices d
    join hugshuffle_private.profiles p on p.user_id=d.owner_id and p.couple_id=d.couple_id
    cross join lateral (
      select id from hugshuffle_private.push_jobs q
      where q.device_id=d.id and q.next_try<=now() and q.available<=now()
      order by q.available,q.id limit 1
    ) j
    where (d.last_push is null or d.last_push<=now()-interval '10 minutes')
      and mod(extract(hour from now() at time zone d.zone)::int-d.quiet_from+24,24)
        >= mod(d.quiet_until-d.quiet_from+24,24)
    order by d.last_push nulls first,d.id limit 20 for update of d skip locked
  ), touched as (
    update hugshuffle_private.push_devices d set last_push=now()
      from picked x where d.id=x.id returning x.token,x.job
  ), leased as (
    update hugshuffle_private.push_jobs j set lease=gen_random_uuid(),
      attempts=j.attempts+1,next_try=now()+interval '10 minutes'
      from touched t where j.id=t.job returning t.token,j.id,j.lease
  ) select coalesce(jsonb_agg(to_jsonb(l)),'[]'::jsonb) into result from leased l;
  return result;
end;
$$;

create function public.finish_partner_push(job_id uuid, lease_id uuid, invalid_token boolean)
returns void language plpgsql security definer set search_path='' as $$
declare
  device uuid;
begin
  select device_id into device from hugshuffle_private.push_jobs
    where id=job_id and lease=lease_id;
  if device is null then return; end if;
  perform from hugshuffle_private.push_devices where id=device for update;
  delete from hugshuffle_private.push_jobs where id=job_id and lease=lease_id;
  if not found then return; end if;
  if invalid_token then
    delete from hugshuffle_private.push_devices where id=device;
  else
    -- Collapse bursts of partner activity, excluding still-sealed messages.
    delete from hugshuffle_private.push_jobs where device_id=device and available<=now();
  end if;
end;
$$;

revoke execute on function hugshuffle_private.queue_push(),public.claim_partner_push(),
  public.finish_partner_push(uuid,uuid,boolean),public.disable_all_push(),
  public.push_preference(text,boolean,text,int,int) from public,anon,authenticated;
grant execute on function public.disable_all_push(),public.push_preference(text,boolean,text,int,int) to authenticated;
grant execute on function public.claim_partner_push(),public.finish_partner_push(uuid,uuid,boolean) to service_role;
commit;
