-- HugShuffle editorial and support service. Staff grants are out-of-band only.
begin;
create index awards_by_day on hugshuffle_private.xp_transactions(day, reason, couple_id);
create table hugshuffle_private.staff (
  account uuid primary key references auth.users on delete cascade,
  duty text not null check(duty in ('editor','support','owner'))
);
create table hugshuffle_private.bulletins (
  slug text check(slug ~ '^[a-z][a-z0-9-]{1,59}$'),
  locale text check(locale in ('en','fr','es','de','pt','it')),
  kind text not null check(kind in ('event','question','challenge','date','pack','campaign','promotion')),
  title text not null check (length(btrim(title)) between 1 and 80),
  body text not null check (length(btrim(body)) between 1 and 1200),
  live boolean not null,
  starts timestamptz,
  ends timestamptz,
  changed timestamptz not null default clock_timestamp(),
  primary key(slug,locale),
  check (starts is null or ends is null or starts < ends)
);
create table hugshuffle_private.community_flags (
  feature text primary key check(feature in ('activities','news','promotions')),
  enabled boolean not null default true
);
insert into hugshuffle_private.community_flags values
 ('activities',true),('news',true),('promotions',false);
insert into hugshuffle_private.bulletins(slug,locale,kind,title,body,live) values
 ('playlist','en','date','The two-song date','Each pick a song from the year you met. Take turns telling the other person where it takes you. Dance or listen together.',true),
 ('love-note','en','question','Small surprises','What little surprise from me would brighten a busy day?',true),
 ('art-exchange','en','challenge','A postcard from tomorrow','Sketch an ordinary afternoon you would like to spend together a year from now. Swap your postcards.',true),
 ('tiny-thanks','en','event','Seven days of tiny thanks','For the next seven days, take turns naming one thing you noticed the other person doing. Start with something that made today a little easier.',true);
create table hugshuffle_private.requests (
  id uuid primary key default gen_random_uuid(),
  sender uuid not null references auth.users on delete cascade,
  topic text not null check (topic in ('support','abuse','deletion','billing','content')),
  message text not null check(length(btrim(message)) between 1 and 1400),
  status text not null default 'open' check(status in ('open','reviewing','closed')),
  reply text not null default '' check(length(reply)<=1400),
  sent timestamptz not null default now(),
  changed timestamptz not null default clock_timestamp()
);
create index requests_by_sender on hugshuffle_private.requests(sender,sent desc);
create index requests_by_status on hugshuffle_private.requests(status,sent desc);
create table hugshuffle_private.staff_audit (
  seq bigint generated always as identity primary key,
  actor uuid references auth.users on delete set null,
  action text not null,
  target text not null,
  at_time timestamptz not null default clock_timestamp()
);
create table hugshuffle_private.activity_opt_in (
  account uuid primary key references auth.users on delete cascade,
  consented_at timestamptz not null default now()
);
create table hugshuffle_private.community_activity (
  account uuid references hugshuffle_private.activity_opt_in on delete cascade,
  day date default (now() at time zone 'UTC')::date,
  kind text check(kind in ('visit','event','question','challenge','date','pack','campaign','promotion')),
  primary key(account,day,kind)
);
create index community_daily on hugshuffle_private.community_activity(day,kind);
alter table hugshuffle_private.staff enable row level security;
alter table hugshuffle_private.bulletins enable row level security;
alter table hugshuffle_private.community_flags enable row level security;
alter table hugshuffle_private.requests enable row level security;
alter table hugshuffle_private.staff_audit enable row level security;
alter table hugshuffle_private.activity_opt_in enable row level security;
alter table hugshuffle_private.community_activity enable row level security;
revoke all on hugshuffle_private.staff, hugshuffle_private.bulletins,
  hugshuffle_private.community_flags,hugshuffle_private.requests,hugshuffle_private.staff_audit,
  hugshuffle_private.activity_opt_in,hugshuffle_private.community_activity from public, anon, authenticated;

-- Signed-in users see currently published content and their own correspondence.
create function public.community_feed(language_code text default 'en') returns jsonb
language plpgsql security definer stable set search_path='' as $$
declare me uuid:=hugshuffle_private.viewer();
begin
return jsonb_build_object(
  'tracking',exists(select from hugshuffle_private.activity_opt_in where account=me),
  'activity',coalesce((select jsonb_agg(jsonb_build_object('day',day,'kind',kind) order by day desc)
    from hugshuffle_private.community_activity where account=me),'[]'),
  'items',coalesce((select jsonb_agg(to_jsonb(row_data) order by changed desc) from (
    select distinct on (slug) slug,locale,kind,title,body,starts,ends,changed
    from hugshuffle_private.bulletins b join hugshuffle_private.community_flags f
      on f.feature=case b.kind when 'promotion' then 'promotions'
        when 'campaign' then 'news' else 'activities' end
    where b.live and f.enabled and (b.starts is null or b.starts<=now()) and (b.ends is null or b.ends>now())
      and locale in ('en',language_code)
    order by slug,(locale=language_code) desc
  ) row_data),'[]'),
  'requests',coalesce((select jsonb_agg(to_jsonb(r)-'sender' order by r.sent desc)
    from hugshuffle_private.requests r where r.sender=me),'[]')
);
end;
$$;

create function public.community_consent(enabled boolean) returns void
language plpgsql security definer set search_path='' as $$
declare me uuid:=hugshuffle_private.viewer();
begin
  if enabled then
    insert into hugshuffle_private.activity_opt_in(account) values(me) on conflict do nothing;
  else
    delete from hugshuffle_private.activity_opt_in where account=me;
  end if;
end;
$$;

create function public.community_count(activity_kind text) returns void
language plpgsql security definer set search_path='' as $$
declare me uuid:=hugshuffle_private.viewer();
begin
  perform from hugshuffle_private.activity_opt_in where account=me for key share;
  if not found then return; end if;
  delete from hugshuffle_private.community_activity
    where account=me and day<(now() at time zone 'UTC')::date-29;
  insert into hugshuffle_private.community_activity(account,kind) values(me,activity_kind)
    on conflict do nothing;
end;
$$;

create function public.community_request(category text, note text) returns uuid
language plpgsql security definer set search_path='' as $$
declare me uuid:=hugshuffle_private.viewer(); created uuid;
begin
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('request:'||me::text,0));
  if (select count(*) from hugshuffle_private.requests
      where sender=me and sent>now()-interval '24 hours')>=5 then
    raise exception 'Daily request limit reached.';
  end if;
  insert into hugshuffle_private.requests(sender,topic,message)
    values(me,category,btrim(note,E' \t\r\n')) returning id into created;
  return created;
end;
$$;

-- Staff access requires an explicit database grant, a signed MFA assertion
-- and the original, still-live session. User-controlled metadata is ignored.
create function hugshuffle_private.staff_duty() returns text
language plpgsql security definer stable set search_path='' as $$
declare job text;
begin
  select duty into job from hugshuffle_private.staff s
    join auth.sessions a on a.user_id=s.account
    where s.account=hugshuffle_private.viewer() and auth.jwt()->>'aal'='aal2'
    and a.id::text=auth.jwt()->>'session_id'
    and a.created_at>now()-interval '60 minutes';
  if job is null then raise insufficient_privilege using message='Staff sign-in required.'; end if;
  return job;
end;
$$;
revoke all on function hugshuffle_private.staff_duty() from public,anon,authenticated;

create function public.staff_dashboard(section text, page_index integer default 0) returns jsonb
language plpgsql security definer set search_path='' as $$
declare job text:=hugshuffle_private.staff_duty(); data jsonb;
  page_start integer:=50*greatest(0,least(page_index,100000));
  utc_today date:=(now() at time zone 'UTC')::date;
  ai_usage jsonb;
begin
  if section='overview' then
    -- Migration 006 is optional. Only the owner sees project-wide spending limits.
    if job='owner' and to_regclass('hugshuffle_private.cupid_month') is not null then
      select jsonb_build_object('calls',calls,'reserved_cents',reserved_cents)
        into ai_usage from hugshuffle_private.cupid_month
        where period=date_trunc('month',utc_today)::date;
    end if;
    data:=jsonb_build_object(
      'accounts',(select count(*) from auth.users),
      'profiles',(select count(*) from hugshuffle_private.profiles),
      'pairs',(select count(*) from hugshuffle_private.couples),
      'pairs_7d',(select count(distinct couple_id) from hugshuffle_private.xp_transactions where day>=utc_today-6 and reason='daily'),
      'reveals_today',(select count(*) from hugshuffle_private.xp_transactions where day=utc_today and reason='daily'),
      'subscribers',(select count(distinct purchaser) from hugshuffle_private.subscriptions where valid_until>now() and not revoked),
      'billing',(select jsonb_object_agg(provider,n) from (
        select provider,count(*) n from hugshuffle_private.subscriptions
        where valid_until>now() and not revoked group by provider) v),
      'open',(select count(*) from hugshuffle_private.requests where status<>'closed'),
      'published',(select count(*) from hugshuffle_private.bulletins
        where live and (starts is null or starts<=now()) and (ends is null or ends>now())),
      'accounts_7d',(select count(*) from auth.users where created_at>=now()-interval '7 days'),
      'packs',(select count(*) from hugshuffle_private.pack_purchases where not revoked),
      'remote_7d',(select count(distinct couple_id) from hugshuffle_private.xp_transactions
        where day>=utc_today-6 and reason='remote'),
      'pending',(select count(*) from hugshuffle_private.partner_invitations where expires_at>now()),
      'storage',pg_size_pretty(pg_total_relation_size('hugshuffle_private.postcards')),
      'cupid',ai_usage,
      'week',(select jsonb_agg(jsonb_build_object('day',utc_today-d,'count',
        (select count(*) from hugshuffle_private.xp_transactions where day=utc_today-d and reason='daily')) order by d desc)
        from generate_series(0,6) d),
      'opt_ins',(select count(*) from hugshuffle_private.activity_opt_in),
      'activity',(select jsonb_object_agg(kind,n) from (
        select kind,count(distinct account) n from hugshuffle_private.community_activity
        where day>=utc_today-29 group by kind having count(distinct account)>=5) v)
    );
  elsif section='catalog' and job in ('owner','editor') then
    select jsonb_agg(to_jsonb(x)) into data from (
      select * from hugshuffle_private.bulletins order by changed desc,slug,locale
      limit 51 offset page_start) x;
  elsif section='flags' and job in ('owner','editor') then
    select jsonb_agg(to_jsonb(f) order by feature) into data from hugshuffle_private.community_flags f;
  elsif section='requests' and job in ('owner','support') then
    select jsonb_agg(to_jsonb(x)-'sender') into data from (
      select * from hugshuffle_private.requests
      order by status='closed',topic<>'abuse',sent desc,id limit 51 offset page_start) x;
    insert into hugshuffle_private.staff_audit(actor,action,target)
      values(auth.uid(),'view inbox','page '||page_start/50);
  elsif section='audit' and job='owner' then
    select jsonb_agg(to_jsonb(x)) into data from (
      select * from hugshuffle_private.staff_audit order by seq desc limit 51 offset page_start) x;
  else raise insufficient_privilege using message='Access denied.'; end if;
  return jsonb_build_object('duty',job,'data',coalesce(data,'[]'));
end;
$$;

-- The changed timestamp must match for every edit, preventing lost updates.
create function public.staff_save(section text, item jsonb) returns void
language plpgsql security definer set search_path='' as $$
declare job text:=hugshuffle_private.staff_duty(); target_id text; verb text;
begin
  if section='catalog' and job in ('owner','editor') then
    target_id:=(item->>'slug')||'/'||(item->>'locale');
    if item->>'changed' is null then
      insert into hugshuffle_private.bulletins(slug,locale,kind,title,body,live,starts,ends)
      values(item->>'slug',item->>'locale',item->>'kind',item->>'title',item->>'body',
        (item->>'live')::boolean,(item->>'starts')::timestamptz,(item->>'ends')::timestamptz);
    else
      update hugshuffle_private.bulletins set kind=item->>'kind',title=item->>'title',body=item->>'body',
        live=(item->>'live')::boolean,starts=(item->>'starts')::timestamptz,ends=(item->>'ends')::timestamptz,
        changed=clock_timestamp()
      where slug=item->>'slug' and locale=item->>'locale' and changed=(item->>'changed')::timestamptz;
      if not found then raise exception 'Refresh before editing.'; end if;
    end if;
    verb:=case when (item->>'live')::boolean then 'publish' else 'save draft' end;
  elsif section='flags' and job='owner' then
    update hugshuffle_private.community_flags set enabled=(item->>'enabled')::boolean
      where feature=item->>'feature' and enabled<>(item->>'enabled')::boolean;
    if not found then raise exception 'Refresh before editing.'; end if;
    verb:=case when (item->>'enabled')::boolean then 'enable' else 'disable' end;
    target_id:=item->>'feature';
  elsif section='requests' and job in ('owner','support') then
    update hugshuffle_private.requests set status=item->>'status',reply=item->>'reply',changed=clock_timestamp()
      where id=(item->>'id')::uuid and changed=(item->>'changed')::timestamptz;
    if not found then raise exception 'Refresh before editing.'; end if;
    target_id:=item->>'id';
    verb:='ticket '||(item->>'status');
  else raise insufficient_privilege using message='Access denied.'; end if;
  insert into hugshuffle_private.staff_audit(actor,action,target) values(auth.uid(),verb,target_id);
end;
$$;
revoke all on function public.community_feed(text),public.community_consent(boolean),
  public.community_count(text),public.community_request(text,text),public.staff_dashboard(text,integer),
  public.staff_save(text,jsonb) from public,anon,authenticated;
grant execute on function public.community_feed(text),public.community_consent(boolean),
  public.community_count(text),public.community_request(text,text),public.staff_dashboard(text,integer),
  public.staff_save(text,jsonb) to authenticated;
create function public.seasonal_feed(language_code text default 'en') returns jsonb
language sql stable security definer set search_path='' as $$
  select public.community_feed(language_code)->'items';
$$;

-- A referral is a low-stakes bonus, never a pairing code or paid entitlement.
create table hugshuffle_private.friend_codes (
  owner_id uuid primary key references auth.users on delete cascade,
  code text not null unique default upper(left(encode(sha256(uuid_send(gen_random_uuid())), 'hex'), 16)),
  last_attempt timestamptz
);
create table hugshuffle_private.friend_rewards (
  recipient uuid primary key references auth.users on delete cascade,
  partner uuid unique not null references auth.users on delete cascade,
  inviter uuid references auth.users on delete set null,
  earned timestamptz not null default now(),
  check (recipient<>partner and inviter not in (recipient,partner))
);
create index friends_by_inviter on hugshuffle_private.friend_rewards(inviter);
alter table hugshuffle_private.friend_codes enable row level security;
alter table hugshuffle_private.friend_rewards enable row level security;
revoke all on hugshuffle_private.friend_codes,hugshuffle_private.friend_rewards from public,anon,authenticated;
create function public.friend_bonus(invitation text default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare
  me uuid:=hugshuffle_private.viewer();
  own_code text;
  other uuid;
  inviter_id uuid;
  valid boolean;
  claimed boolean:=false;
  unlocked boolean;
begin
  select partner.user_id into other from hugshuffle_private.profiles p
    join hugshuffle_private.profiles partner on partner.couple_id=p.couple_id and partner.user_id<>me
    where p.user_id=me and exists(select from hugshuffle_private.xp_transactions x
      where x.couple_id=p.couple_id and x.reason='daily');
  valid:=other is not null;
  if valid then
    insert into hugshuffle_private.friend_codes(owner_id) values(me) on conflict do nothing;
    select code into own_code from hugshuffle_private.friend_codes where owner_id=me;
  end if;
  if valid and invitation is not null then
    update hugshuffle_private.friend_codes set last_attempt=clock_timestamp()
      where owner_id=me and (last_attempt is null or last_attempt<now()-interval '15 seconds');
    if found then
      select owner_id into inviter_id from hugshuffle_private.friend_codes
        where code=upper(trim(invitation)) and owner_id not in (me,other);
      if inviter_id is not null then
        perform from hugshuffle_private.profiles where user_id in (me,other,inviter_id)
          order by user_id for update;
        if exists(select from hugshuffle_private.profiles a join hugshuffle_private.profiles b
           on a.couple_id=b.couple_id join hugshuffle_private.profiles c on c.couple_id<>a.couple_id
           where a.user_id=me and b.user_id=other and c.user_id=inviter_id
           and c.created_at<least(a.created_at,b.created_at)
           and exists(select from hugshuffle_private.xp_transactions x
             where x.couple_id=a.couple_id and x.reason='daily'))
           and not exists(select from hugshuffle_private.friend_rewards
             where recipient in (me,other) or partner in (me,other))
           and not exists(select from hugshuffle_private.blocks
             where blocker=inviter_id and blocked in (me,other) or blocked=inviter_id and blocker in (me,other))
        then
          insert into hugshuffle_private.friend_rewards(recipient,partner,inviter) values(me,other,inviter_id)
          on conflict do nothing;
          claimed:=found;
        end if;
      end if;
    end if;
  end if;
  unlocked:=exists(select from hugshuffle_private.friend_rewards where me in (recipient,partner,inviter));
  return jsonb_build_object('code',own_code,'claimed',claimed,'rewards',case when unlocked then
    jsonb_build_array('If we could keep one afternoon in a snow globe, which one would you choose?',
      'Which tiny moment would make the best opening scene of a film about us?',
      'What could we teach each other in the time it takes to make tea?',
      'If our inside jokes were a museum, what would be the first exhibit?',
      'What would we write on a postcard to ourselves five summers from now?')
    else '[]'::jsonb end);
end;
$$;
revoke all on function public.friend_bonus(text),public.seasonal_feed(text) from public,anon,authenticated;
grant execute on function public.friend_bonus(text),public.seasonal_feed(text) to authenticated;
-- Export only the account's own support correspondence, activities and purchase
-- states. No partner IDs, staff IDs, billing receipt keys or invite codes.
alter function public.export_my_data() rename to export_with_games;
alter function public.export_with_games() set schema hugshuffle_private;
revoke execute on function hugshuffle_private.export_with_games() from public,anon,authenticated;
create function public.export_my_data() returns jsonb
language sql stable security definer set search_path='' as $$
  with who as (select hugshuffle_private.viewer() as me)
  select hugshuffle_private.export_with_games() || jsonb_build_object(
    'requests', coalesce((select jsonb_agg(to_jsonb(r)-'sender' order by sent)
      from hugshuffle_private.requests r where r.sender=who.me),'[]'),
    'activity_consent', (select consented_at from hugshuffle_private.activity_opt_in
      where account=who.me),
    'activities', coalesce((select jsonb_agg(jsonb_build_object('day',day,'kind',kind) order by day)
      from hugshuffle_private.community_activity where account=who.me),'[]'),
    'packs', coalesce((select jsonb_agg(jsonb_build_object('product',product,'provider',provider,
      'revoked',revoked,'updated',event_at) order by event_at)
      from hugshuffle_private.pack_purchases where purchaser=who.me),'[]'),
    'friend_bonus',exists(select from hugshuffle_private.friend_rewards
      where who.me in (recipient,partner,inviter))
  ) from who;
$$;
revoke execute on function public.export_my_data() from public,anon,authenticated;
grant execute on function public.export_my_data() to authenticated;
commit;
