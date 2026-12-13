-- An export includes the caller's answers only. No partner IDs, invitation
-- hashes, purchase identifiers, session tokens or authentication secrets.
begin;

create function public.export_my_data() returns jsonb
language sql stable security definer set search_path = '' as $$
  with ctx as (select hugshuffle_private.viewer() as me)
  select jsonb_build_object(
    'exported_at', now(),
    'user_id', ctx.me,
    'email', account.email,
    'display_name', p.display_name,
    'created_at', account.created_at,
    'connected', p.couple_id is not null,
    'answers', coalesce((
      select jsonb_agg(jsonb_build_object(
        'day', a.day, 'question_id', a.question_id, 'answer', a.answer, 'submitted_at', a.created_at
      ) order by a.day) from hugshuffle_private.question_answers a where a.author = ctx.me
    ), '[]'::jsonb),
    'awards', coalesce((
      select jsonb_agg(jsonb_build_object(
        'day', x.day, 'points', x.points, 'reason', x.reason
      ) order by x.day) from hugshuffle_private.xp_transactions x where x.couple_id = p.couple_id
    ), '[]'::jsonb),
    'subscriptions', coalesce((
      select jsonb_agg(jsonb_build_object(
        'provider', s.provider, 'valid_until', s.valid_until, 'revoked', s.revoked
      )) from hugshuffle_private.subscriptions s where s.purchaser = ctx.me
    ), '[]'::jsonb)
  )
  from ctx join auth.users account on account.id = ctx.me
  left join hugshuffle_private.profiles p on p.user_id = ctx.me;
$$;

-- Dedicated HugShuffle Supabase project only. Use the original session's
-- server timestamp, not the issue time of a silently refreshed access token.
create function public.delete_my_account() returns void
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := hugshuffle_private.viewer();
begin
  if not exists (
    select from auth.sessions s where s.user_id = me
      and s.id = (auth.jwt()->>'session_id')::uuid
      and s.created_at >= clock_timestamp() - interval '10 minutes'
  ) then
    raise exception 'Sign out and sign in again to delete your account.';
  end if;
  delete from auth.users where id = me;
end;
$$;

revoke execute on function public.export_my_data(), public.delete_my_account()
  from public, anon, authenticated;
grant execute on function public.export_my_data(), public.delete_my_account() to authenticated;

commit;
