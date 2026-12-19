-- PD1 cards are public. No messages, microphone data or private picks go here.
begin;
create table hugshuffle_private.pocket_dates (
  couple_id uuid primary key references hugshuffle_private.couples(id) on delete cascade,
  id uuid unique not null default gen_random_uuid(),
  host_seat smallint not null check (host_seat in (1,2)),
  activity int not null check (activity between 0 and 47),
  step int not null default -1 check (step between -1 and 4),
  ready_seat smallint check (ready_seat is null or (ready_seat in (1,2) and step between 0 and 3)),
  expires_at timestamptz not null default now() + interval '24 hours'
);
alter table hugshuffle_private.pocket_dates enable row level security;
revoke all on hugshuffle_private.pocket_dates from public,anon,authenticated;

-- One lock serializes this room with disconnect, deletion and the other player.
-- An operation always addresses the exact invitation and step the caller saw.
create function public.change_pocket_date(
  expected_couple uuid, operation text, room_id uuid default null,
  expected_step int default null, activity int default null
) returns void language plpgsql security definer set search_path='' as $$
declare
  me uuid := hugshuffle_private.lock_pair(expected_couple);
  seat_no smallint;
  current_room hugshuffle_private.pocket_dates%rowtype;
begin
  select p.seat into strict seat_no from hugshuffle_private.profiles p
    where p.couple_id=$1 and p.user_id=me;
  delete from hugshuffle_private.pocket_dates d where d.couple_id=$1 and d.expires_at<=now();
  select * into current_room from hugshuffle_private.pocket_dates d where d.couple_id=$1;
  if operation='invite' then
    if current_room.id is not null or room_id is not null or expected_step is not null then
      raise exception 'A pocket date is already open. Refresh to see it.';
    end if;
    if activity is null or activity not between 0 and 47 then raise exception 'Pick another card.'; end if;
    insert into hugshuffle_private.pocket_dates(couple_id,host_seat,activity) values($1,seat_no,$5);
    return;
  end if;
  if current_room.id is null or current_room.id is distinct from room_id
    or current_room.step is distinct from expected_step or activity is not null then
    raise exception 'This date changed. Refresh before trying again.';
  end if;
  if operation='leave' then
    delete from hugshuffle_private.pocket_dates where id=room_id;
    return;
  elsif operation='join' and current_room.step=-1 and seat_no<>current_room.host_seat then
    current_room.step:=0;
  elsif operation='ready' and current_room.step between 0 and 3 then
    if current_room.ready_seat=seat_no then return;
    elsif current_room.ready_seat is null then current_room.ready_seat:=seat_no;
    else
      current_room.step:=current_room.step+1;
      current_room.ready_seat:=null;
    end if;
  elsif operation='hold' and current_room.ready_seat=seat_no then
    current_room.ready_seat:=null;
  else
    raise exception 'Unavailable on this step. Refresh and try again.';
  end if;
  update hugshuffle_private.pocket_dates set step=current_room.step,ready_seat=current_room.ready_seat,
    expires_at=now()+interval '24 hours' where id=room_id;
end;
$$;
revoke all on function public.change_pocket_date(uuid,text,uuid,int,int) from public,anon,authenticated;
grant execute on function public.change_pocket_date(uuid,text,uuid,int,int) to authenticated;

-- Restrict snapshots to the current viewer. Do not publish the other person's
-- readiness, user identifiers or internal seat numbers.
create function hugshuffle_private.pocket_for_viewer() returns jsonb
language sql stable security definer set search_path='' as $$
  select jsonb_build_object('id',d.id,'activity',d.activity,'step',d.step,
    'host',d.host_seat=p.seat,'ready',coalesce(d.ready_seat=p.seat,false),'expires',d.expires_at)
  from hugshuffle_private.pocket_dates d join hugshuffle_private.profiles p using (couple_id)
  where p.user_id=hugshuffle_private.viewer() and d.expires_at>now()
$$;
revoke all on function hugshuffle_private.pocket_for_viewer() from public,anon,authenticated;

alter function public.distance_state(uuid) set schema hugshuffle_private;
revoke all on function hugshuffle_private.distance_state(uuid) from public,anon,authenticated;
create function public.distance_state(expected_couple uuid) returns jsonb
language sql stable security definer set search_path='' as $$
  select hugshuffle_private.distance_state($1) ||
    jsonb_build_object('pocket',hugshuffle_private.pocket_for_viewer())
$$;

alter function public.export_my_data() rename to export_before_pocket;
alter function public.export_before_pocket() set schema hugshuffle_private;
revoke all on function hugshuffle_private.export_before_pocket() from public,anon,authenticated;
create function public.export_my_data() returns jsonb
language sql stable security definer set search_path='' as $$
  select hugshuffle_private.export_before_pocket() ||
    jsonb_build_object('pocket',hugshuffle_private.pocket_for_viewer())
$$;
revoke all on function public.distance_state(uuid), public.export_my_data() from public,anon,authenticated;
grant execute on function public.distance_state(uuid), public.export_my_data() to authenticated;

-- For a scheduled owner job on hosted projects. Expired rows are also
-- overwritten by the next invitation and removed on partner separation.
create function hugshuffle_private.purge_expired_dates() returns void
language sql security definer set search_path='' as $$
  delete from hugshuffle_private.pocket_dates where expires_at <= now()
$$;
revoke all on function hugshuffle_private.purge_expired_dates() from public,anon,authenticated;
commit;
