-- A code holder can check the display name before pairing. An expired,
-- blocked, self, already used or throttled invitation returns an empty object.
begin;
create function public.preview_invite(code text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := hugshuffle_private.viewer();
  token text := upper(translate($1,' -',''));
  attempt_at timestamptz := clock_timestamp();
  label text;
begin
  -- Share the redemption quota, including invalid and canceled lookups.
  insert into hugshuffle_private.invitation_attempts as prev(user_id, window_start, used)
    values (me, attempt_at, 1)
    on conflict (user_id) do update set
      window_start = case when prev.window_start <= attempt_at - interval '15 minutes'
                          then attempt_at else prev.window_start end,
      used = case when prev.window_start <= attempt_at - interval '15 minutes'
                  then 1 else prev.used + 1 end
    where prev.used < 10 or prev.window_start <= attempt_at - interval '15 minutes';
  if not found or token is null or token !~ '^[0-9A-F]{16}$' then
    return '{}'::jsonb;
  end if;

  select p.display_name into label
    from hugshuffle_private.partner_invitations i
    join hugshuffle_private.profiles p on p.user_id = i.owner_id
    join hugshuffle_private.profiles requester on requester.user_id = me
    where i.digest = sha256(convert_to(token,'UTF8'))
      and i.owner_id <> me and p.couple_id is null and requester.couple_id is null
      and i.expires_at > clock_timestamp()
      and not exists(select from hugshuffle_private.blocks where
        (blocker = i.owner_id and blocked = me) or
        (blocked = i.owner_id and blocker = me));
  if label is null then return '{}'::jsonb; end if;
  return jsonb_build_object('name', label);
end;
$$;
revoke execute on function public.preview_invite(text) from public, anon, authenticated;
grant execute on function public.preview_invite(text) to authenticated;
commit;
