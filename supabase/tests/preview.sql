begin;
set local plpgsql.check_asserts = on;
do $$
declare
  alice uuid := gen_random_uuid();
  bo uuid := gen_random_uuid();
  request_code text;
begin
  insert into auth.users(id) values (alice), (bo);
  assert not has_function_privilege('anon','public.preview_invite(text)','execute');
  set local role authenticated;
  perform set_config('request.jwt.claim.sub',alice::text,true);
  perform public.set_profile('Alice');
  request_code := public.create_invite();
  assert public.preview_invite(request_code) = '{}'::jsonb;
  perform set_config('request.jwt.claim.sub',bo::text,true);
  assert public.preview_invite(request_code) = '{}'::jsonb;
  perform public.set_profile('Bo');
  assert public.preview_invite('bogus') = '{}'::jsonb;
  assert public.preview_invite(lower(request_code)) = '{"name":"Alice"}'::jsonb;
  assert public.couple_status()->>'couple_id' is null;
  assert public.join_couple(request_code);
  assert public.preview_invite(request_code) = '{}'::jsonb;
  perform public.block_partner((public.couple_status()->>'couple_id')::uuid);
  perform set_config('request.jwt.claim.sub',alice::text,true);
  request_code := public.create_invite();
  perform set_config('request.jwt.claim.sub',bo::text,true);
  assert public.preview_invite(request_code) = '{}'::jsonb;
  reset role;
  delete from hugshuffle_private.blocks where blocker=bo;
  update hugshuffle_private.invitation_attempts set used=10 where user_id=bo;
  set local role authenticated;
  assert public.preview_invite(request_code) = '{}'::jsonb;
end;
$$;
rollback;
