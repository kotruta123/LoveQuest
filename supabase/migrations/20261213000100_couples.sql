-- Run as the project database owner. Do not expose hugshuffle_private in the Data API.
-- This schema has no user-facing table policies or realtime publications.
begin;

create schema hugshuffle_private;
revoke all on schema hugshuffle_private from public, anon, authenticated;

create table hugshuffle_private.couples (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now()
);

-- The nullable pair of columns gives each user one seat at most, and each
-- couple exactly two available seats. Both seats are taken in one transaction.
create table hugshuffle_private.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 40),
  couple_id uuid references hugshuffle_private.couples(id),
  seat smallint check (seat in (1, 2)),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((couple_id is null) = (seat is null)),
  unique (couple_id, seat)
);

create table hugshuffle_private.partner_invitations (
  owner_id uuid primary key references hugshuffle_private.profiles(user_id) on delete cascade,
  digest bytea not null unique,
  expires_at timestamptz not null
);

create table hugshuffle_private.invitation_attempts (
  user_id uuid primary key references auth.users(id) on delete cascade,
  window_start timestamptz not null,
  used int not null check (used between 1 and 10)
);

create table hugshuffle_private.blocks (
  blocker uuid references auth.users(id) on delete cascade,
  blocked uuid references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker, blocked),
  check (blocker <> blocked)
);
create index blocks_by_target on hugshuffle_private.blocks(blocked);

create table hugshuffle_private.question_answers (
  couple_id uuid references hugshuffle_private.couples(id) on delete cascade,
  day date not null,
  author uuid references hugshuffle_private.profiles(user_id) on delete cascade,
  question_id smallint not null check (question_id between 0 and 199),
  answer text not null check (char_length(answer) between 1 and 1500),
  created_at timestamptz not null default now(),
  primary key (couple_id, day, author)
);
create index answers_by_author on hugshuffle_private.question_answers(author);

-- An append-only award ledger. There is no client-supplied score or receipt.
create table hugshuffle_private.xp_transactions (
  couple_id uuid references hugshuffle_private.couples(id) on delete cascade,
  day date not null,
  reason text not null check (reason = 'daily'),
  points int not null check (points = 10),
  created_at timestamptz not null default now(),
  primary key (couple_id, day, reason)
);

-- Only a verified billing worker may write this table, via record_subscription.
-- Purchases belong to one account. Access for the other member is derived live.
create table hugshuffle_private.subscriptions (
  provider text check (provider in ('apple', 'google', 'web')),
  original_transaction text check (char_length(original_transaction) between 1 and 512),
  purchaser uuid references auth.users(id) on delete cascade not null,
  valid_until timestamptz not null,
  revoked boolean not null,
  event_at timestamptz not null,
  primary key (provider, original_transaction)
);
create index subscriptions_by_purchaser on hugshuffle_private.subscriptions(purchaser);

alter table hugshuffle_private.couples enable row level security;
alter table hugshuffle_private.profiles enable row level security;
alter table hugshuffle_private.partner_invitations enable row level security;
alter table hugshuffle_private.invitation_attempts enable row level security;
alter table hugshuffle_private.blocks enable row level security;
alter table hugshuffle_private.question_answers enable row level security;
alter table hugshuffle_private.xp_transactions enable row level security;
alter table hugshuffle_private.subscriptions enable row level security;
revoke all on all tables in schema hugshuffle_private from public, anon, authenticated;

create function hugshuffle_private.viewer() returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare
  viewer_id uuid := auth.uid();
begin
  if viewer_id is null or not exists(select from auth.users where id = viewer_id) then
    raise exception 'Please sign in again.';
  end if;
  return viewer_id;
end;
$$;

-- Freeze the order of the first 200 entries in lib/catalog.dart across clients.
create function hugshuffle_private.daily_id(day date) returns integer
language sql immutable strict set search_path = '' as $$
  select ((day - date '2026-01-01') % 200 + 200) % 200;
$$;

create function public.set_profile(display_name text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  clean_name text := btrim($1, E' \t\r\n');
begin
  if clean_name is null or char_length(clean_name) not between 1 and 40
     or clean_name ~ '[[:cntrl:]]' then
    raise exception 'Choose a name with 1 to 40 characters.';
  end if;
  insert into hugshuffle_private.profiles(user_id, display_name)
  values (hugshuffle_private.viewer(), clean_name)
  on conflict (user_id) do update
    set display_name = excluded.display_name, updated_at = now();
end;
$$;

create function public.create_invite() returns text
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := hugshuffle_private.viewer();
  -- Hash a random UUID first to avoid including the fixed version/variant bits.
  token text := upper(left(encode(sha256(uuid_send(gen_random_uuid())), 'hex'), 16));
begin
  perform from hugshuffle_private.profiles
    where user_id = me and couple_id is null for update;
  if not found then
    raise exception 'Set a name and disconnect any current partner first.';
  end if;
  insert into hugshuffle_private.partner_invitations(owner_id, digest, expires_at)
    values (me, sha256(convert_to(token, 'UTF8')), clock_timestamp() + interval '24 hours')
    on conflict (owner_id) do update
      set digest = excluded.digest, expires_at = excluded.expires_at;
  return token;
end;
$$;

create function public.cancel_invite() returns void
language sql security definer set search_path = '' as $$
  delete from hugshuffle_private.partner_invitations where owner_id = hugshuffle_private.viewer();
$$;

create function public.join_couple(code text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := hugshuffle_private.viewer();
  token text := upper(translate($1, ' -', ''));
  token_hash bytea := sha256(convert_to(token, 'UTF8'));
  inviter uuid;
  new_pair uuid;
  available int;
  attempt_at timestamptz := clock_timestamp();
begin
  -- Return false for invalid tokens instead of raising, since a thrown error
  -- would roll back the quota update. Each account has a fixed 15-minute window.
  insert into hugshuffle_private.invitation_attempts as prev(user_id, window_start, used)
    values (me, attempt_at, 1)
    on conflict (user_id) do update set
      window_start = case when prev.window_start <= attempt_at - interval '15 minutes'
                          then attempt_at else prev.window_start end,
      used = case when prev.window_start <= attempt_at - interval '15 minutes'
                  then 1 else prev.used + 1 end
    where prev.used < 10 or prev.window_start <= attempt_at - interval '15 minutes';
  if not found then return false; end if;

  select owner_id into inviter from hugshuffle_private.partner_invitations
    where digest = token_hash and owner_id <> me;
  if inviter is null then
    return false;
  end if;

  -- Concurrent redemptions, reciprocal invites and reissues all serialize
  -- on the profiles. Always acquire both row locks in the same order.
  perform from hugshuffle_private.profiles
    where user_id in (me, inviter) and couple_id is null order by user_id for update;
  get diagnostics available = row_count;
  if available <> 2 or exists (
    select from hugshuffle_private.blocks where
      (blocker = inviter and blocked = me) or (blocker = me and blocked = inviter)
  ) then
    return false;
  end if;

  delete from hugshuffle_private.partner_invitations
    where owner_id = inviter and digest = token_hash and expires_at > clock_timestamp();
  if not found then
    return false;
  end if;
  delete from hugshuffle_private.partner_invitations where owner_id = me;
  insert into hugshuffle_private.couples default values returning id into new_pair;
  update hugshuffle_private.profiles set
    couple_id = new_pair, seat = case when user_id = me then 2 else 1 end, updated_at = now()
    where user_id in (me, inviter);
  return true;
end;
$$;

-- Also run this on deletion of an auth.users account through the profiles FK.
create function hugshuffle_private.clear_couple(pair_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update hugshuffle_private.profiles
    set couple_id = null, seat = null, updated_at = now() where couple_id = pair_id;
  delete from hugshuffle_private.couples where id = pair_id;
end;
$$;

create function hugshuffle_private.after_profile_delete() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform hugshuffle_private.clear_couple(old.couple_id);
  return old;
end;
$$;
create trigger unpair_deleted_member after delete on hugshuffle_private.profiles
  for each row when (old.couple_id is not null)
  execute function hugshuffle_private.after_profile_delete();

-- Locking the couple ensures a simultaneous submit cannot leave partial data.
create function hugshuffle_private.lock_pair(expected_couple uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := hugshuffle_private.viewer();
begin
  perform from hugshuffle_private.couples c
    join hugshuffle_private.profiles p on p.couple_id = c.id
    where c.id = expected_couple and p.user_id = me for update of c;
  if not found then
    raise exception 'Your connection changed. Refresh and try again.';
  end if;
  return me;
end;
$$;

create function public.disconnect_partner(expected_couple uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform hugshuffle_private.lock_pair(expected_couple);
  perform hugshuffle_private.clear_couple(expected_couple);
end;
$$;

create function public.block_partner(expected_couple uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := hugshuffle_private.lock_pair(expected_couple);
begin
  insert into hugshuffle_private.blocks(blocker, blocked)
    select me, user_id from hugshuffle_private.profiles
    where couple_id = expected_couple and user_id <> me;
  perform hugshuffle_private.clear_couple(expected_couple);
end;
$$;

create function public.submit_answer(
  question_id int, answer text, expected_couple uuid, expected_day date
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := hugshuffle_private.lock_pair(expected_couple);
  today date := (clock_timestamp() at time zone 'UTC')::date;
  body text := btrim($2, E' \t\r\n');
begin
  if expected_day is distinct from today
     or $1 is distinct from hugshuffle_private.daily_id(today) then
    raise exception 'A new question is ready. Refresh and try again.';
  end if;
  if body is null or char_length(body) not between 1 and 1500 then
    raise exception 'Enter an answer with 1 to 1500 characters.';
  end if;
  insert into hugshuffle_private.question_answers(couple_id, day, author, question_id, answer)
    values (expected_couple, today, me, $1, body)
    on conflict do nothing;
  if not found then
    if exists (select from hugshuffle_private.question_answers a where
       a.couple_id = expected_couple and a.day = today and a.author = me and a.answer = body)
    then return; end if;
    raise exception 'You already answered today.';
  end if;

  if exists (select from hugshuffle_private.question_answers a where
      a.couple_id = expected_couple and a.day = today and a.author <> me) then
    insert into hugshuffle_private.xp_transactions(couple_id, day, reason, points)
      values (expected_couple, today, 'daily', 10) on conflict do nothing;
  end if;
end;
$$;

-- Single snapshot. The other member's text is never returned before reveal.
create function public.couple_status() returns jsonb
language sql stable security definer set search_path = '' as $$
  with ctx as (select hugshuffle_private.viewer() as me,
                       (statement_timestamp() at time zone 'UTC')::date as today)
  select jsonb_build_object(
    'display_name', p.display_name,
    'couple_id', p.couple_id, 'partner', partner.display_name,
    'day', ctx.today, 'question_id', hugshuffle_private.daily_id(ctx.today),
    'answered', mine.author is not null, 'partner_answered', theirs.author is not null,
    'answer', mine.answer,
    'partner_answer', case when mine.author is not null then theirs.answer end,
    'xp', coalesce((select sum(points) from hugshuffle_private.xp_transactions x
                    where x.couple_id = p.couple_id), 0),
    'premium', exists (select from hugshuffle_private.subscriptions s where
      s.purchaser in (ctx.me, partner.user_id) and not s.revoked and s.valid_until > now())
  )
  from ctx
  left join hugshuffle_private.profiles p on p.user_id = ctx.me
  left join hugshuffle_private.profiles partner on
    partner.couple_id = p.couple_id and partner.user_id <> ctx.me
  left join hugshuffle_private.question_answers mine on
    mine.couple_id = p.couple_id and mine.day = ctx.today and mine.author = ctx.me
  left join hugshuffle_private.question_answers theirs on
    theirs.couple_id = p.couple_id and theirs.day = ctx.today and theirs.author = partner.user_id;
$$;

-- Service role only. This records authoritative provider state, never raw claims
-- from the mobile app. Out-of-order events cannot revive a refunded entitlement.
create function public.record_subscription(
  store text, purchase_id text, owner_id uuid,
  expires timestamptz, is_revoked boolean, provider_event_at timestamptz
) returns void
language plpgsql security definer set search_path = '' as $$
begin
  insert into hugshuffle_private.subscriptions as previous
    (provider, original_transaction, purchaser, valid_until, revoked, event_at)
    values (store, purchase_id, owner_id, expires, is_revoked, provider_event_at)
    on conflict (provider, original_transaction) do update
      set valid_until = excluded.valid_until, revoked = excluded.revoked, event_at = excluded.event_at
    where previous.purchaser = excluded.purchaser
      and (previous.event_at < excluded.event_at or
        (previous.event_at = excluded.event_at and excluded.revoked));
  if not found and exists (
    select from hugshuffle_private.subscriptions where provider = store
     and original_transaction = purchase_id and purchaser <> owner_id
  ) then
    raise exception 'This purchase belongs to another account.';
  end if;
end;
$$;

revoke execute on all functions in schema hugshuffle_private from public, anon, authenticated;
revoke execute on function public.record_subscription(text,text,uuid,timestamptz,boolean,timestamptz)
  from public, anon, authenticated;
grant execute on function public.record_subscription(text,text,uuid,timestamptz,boolean,timestamptz)
  to service_role;
revoke execute on function public.set_profile(text), public.create_invite(), public.cancel_invite(),
  public.join_couple(text), public.disconnect_partner(uuid), public.block_partner(uuid),
  public.submit_answer(int,text,uuid,date), public.couple_status() from public, anon, authenticated;
grant execute on function public.set_profile(text), public.create_invite(), public.cancel_invite(),
  public.join_couple(text), public.disconnect_partner(uuid), public.block_partner(uuid),
  public.submit_answer(int,text,uuid,date), public.couple_status() to authenticated;

commit;
