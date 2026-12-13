-- Run as postgres using psql -v ON_ERROR_STOP=1 against an isolated test database.
-- Exercise real execution privileges and row visibility after each SET LOCAL ROLE.
begin;
set local plpgsql.check_asserts = on;

do $$
declare
  alice uuid := gen_random_uuid();
  bo uuid := gen_random_uuid();
  eve uuid := gen_random_uuid();
  dee uuid := gen_random_uuid();
  invited text;
  other_code text;
  pair_id uuid;
  today date;
  qid int;
  status jsonb;
  sid uuid := gen_random_uuid();
begin
  insert into auth.users(id) values (alice), (bo), (eve), (dee);
  assert not exists (
    select from pg_publication_tables where schemaname = 'hugshuffle_private'
  ), 'Private tables are exposed by a replication publication';
  assert not exists (
    select from pg_tables where schemaname = 'hugshuffle_private' and not rowsecurity
  ), 'RLS is off';
  assert not has_function_privilege('authenticated',
    'public.record_subscription(text,text,uuid,timestamptz,boolean,timestamptz)', 'execute');
  assert not has_schema_privilege('authenticated','hugshuffle_private','usage');

  set local role anon;
  begin
    perform public.couple_status();
    assert false, 'Anonymous status request succeeded';
  exception when insufficient_privilege then null; end;
  set local role authenticated;
  perform set_config('request.jwt.claim.sub', alice::text, true);
  assert public.couple_status()->>'display_name' is null;
  begin
    perform public.set_profile('  ');
    assert false, 'Whitespace name accepted';
  exception when raise_exception then assert sqlerrm like 'Choose a name%'; end;
  perform public.set_profile('  Alice ');
  assert public.couple_status()->>'display_name' = 'Alice';
  invited := public.create_invite();
  assert invited ~ '^[0-9A-F]{16}$';
  assert not public.join_couple(invited), 'Self pairing succeeded';
  perform public.cancel_invite();

  perform set_config('request.jwt.claim.sub', bo::text, true);
  perform public.set_profile('Bo');
  assert not public.join_couple(invited), 'Canceled invite worked';

  perform set_config('request.jwt.claim.sub', alice::text, true);
  invited := public.create_invite();
  reset role;
  update hugshuffle_private.partner_invitations set expires_at = now() - interval '1 min'
    where owner_id = alice;
  set local role authenticated;
  perform set_config('request.jwt.claim.sub', bo::text, true);
  assert not public.join_couple(invited), 'Expired invite worked';
  perform set_config('request.jwt.claim.sub', alice::text, true);
  invited := public.create_invite();
  perform set_config('request.jwt.claim.sub', bo::text, true);
  other_code := public.create_invite();
  assert public.join_couple('  ' || lower(invited));
  status := public.couple_status();
  assert status->>'partner' = 'Alice' and status->>'display_name' = 'Bo';
  pair_id := (status->>'couple_id')::uuid;
  qid := (status->>'question_id')::int;
  today := (status->>'day')::date;
  assert pair_id is not null and qid between 0 and 199;
  assert not (status->>'premium')::boolean;
  begin
    perform public.submit_answer(qid + 1, 'Wrong question', pair_id, today);
    assert false, 'Arbitrary question ID accepted';
  exception when raise_exception then assert sqlerrm like 'A new question%'; end;
  begin
    perform public.submit_answer(qid, 'Wrong day', pair_id, today - 1);
    assert false, 'Prior day accepted';
  exception when raise_exception then assert sqlerrm like 'A new question%'; end;
  begin
    perform public.submit_answer(qid, repeat('x', 1501), pair_id, today);
    assert false, 'Oversize answer accepted';
  exception when raise_exception then assert sqlerrm like 'Enter an answer%'; end;
  perform public.submit_answer(qid, 'From Bo', pair_id, today);
  perform public.submit_answer(qid, 'From Bo', pair_id, today);
  begin
    perform public.submit_answer(qid, 'Changed', pair_id, today);
    assert false, 'Answer was rewritten';
  exception when raise_exception then assert sqlerrm like 'You already answered%'; end;

  perform set_config('request.jwt.claim.sub', eve::text, true);
  perform public.set_profile('Eve');
  assert not public.join_couple(invited), 'Invite was reused';
  assert not public.join_couple(other_code), 'Partner invite persisted';
  begin
    perform public.submit_answer(qid, 'Leak', pair_id, today);
    assert false, 'Outsider submitted';
  exception when raise_exception then assert sqlerrm like 'Your connection%'; end;
  begin
    perform public.disconnect_partner(pair_id);
    assert false, 'Outsider disconnected';
  exception when raise_exception then assert sqlerrm like 'Your connection%'; end;
  assert public.couple_status()->>'partner_answer' is null;
  for i in 1..10 loop
    assert not public.join_couple('invalid');
  end loop;
  reset role;
  assert (select used from hugshuffle_private.invitation_attempts where user_id = eve) = 10;
  update hugshuffle_private.invitation_attempts set window_start = now() - interval '20 minutes'
    where user_id = eve;
  set local role authenticated;
  assert not public.join_couple('invalid');
  reset role;
  assert (select used from hugshuffle_private.invitation_attempts where user_id = eve) = 1;
  set local role authenticated;

  perform set_config('request.jwt.claim.sub', alice::text, true);
  status := public.couple_status();
  assert (status->>'partner_answered')::boolean and status->>'partner_answer' is null;
  assert status->>'xp' = '0';
  assert public.export_my_data()->'answers' = '[]'::jsonb;
  begin
    perform * from hugshuffle_private.question_answers;
    assert false, 'Raw answers readable';
  exception when insufficient_privilege then null; end;
  begin
    perform public.record_subscription('apple', 'test', alice, now() + interval '1 year', false, now());
    assert false, 'Client granted premium';
  exception when insufficient_privilege then null; end;
  perform public.submit_answer(qid, 'From Alice', pair_id, today);
  perform public.submit_answer(qid, 'From Alice', pair_id, today);
  status := public.couple_status();
  assert status->>'xp' = '10' and status->>'partner_answer' = 'From Bo';
  perform set_config('request.jwt.claim.sub', bo::text, true);
  assert public.couple_status()->>'partner_answer' = 'From Alice';
  assert public.export_my_data()->'answers'->0->>'answer' = 'From Bo';
  assert jsonb_array_length(public.export_my_data()->'answers') = 1;

  set local role service_role;
  perform public.record_subscription('google', alice::text, alice, now() - interval '1 minute', false, now());
  set local role authenticated;
  assert not (public.couple_status()->>'premium')::boolean;
  set local role service_role;
  perform public.record_subscription('google', alice::text, alice, now() + interval '1 year', false, now() + interval '1 day');
  set local role authenticated;
  assert (public.couple_status()->>'premium')::boolean;
  perform set_config('request.jwt.claim.sub', eve::text, true);
  assert not (public.couple_status()->>'premium')::boolean;
  perform set_config('request.jwt.claim.sub', bo::text, true);
  set local role service_role;
  begin
    perform public.record_subscription('google', alice::text, eve, now() + interval '1 year', false, now() + interval '2 days');
    assert false, 'Reassigned purchase';
  exception when raise_exception then assert sqlerrm like 'This purchase%'; end;
  perform public.record_subscription('google', alice::text, alice, now() + interval '1 year', true, now() + interval '2 days');
  perform public.record_subscription('google', alice::text, alice, now() + interval '1 year', false, now() + interval '1 day');
  set local role authenticated;
  assert not (public.couple_status()->>'premium')::boolean, 'Stale renewal beat refund';
  set local role service_role;
  perform public.record_subscription('apple', alice::text, alice, now() + interval '1 year', false, now());
  set local role authenticated;
  assert (public.couple_status()->>'premium')::boolean;

  perform public.disconnect_partner(pair_id);
  status := public.couple_status();
  assert status->>'couple_id' is null and status->>'xp' = '0';
  assert status->>'partner_answer' is null and not (status->>'premium')::boolean;
  reset role;
  assert not exists (select from hugshuffle_private.question_answers where couple_id = pair_id);
  assert not exists (select from hugshuffle_private.xp_transactions where couple_id = pair_id);
  set local role authenticated;
  perform set_config('request.jwt.claim.sub', alice::text, true);
  assert (public.couple_status()->>'premium')::boolean;
  invited := public.create_invite();
  perform set_config('request.jwt.claim.sub', bo::text, true);
  assert public.join_couple(invited);
  begin
    perform public.submit_answer(qid, 'Stale', pair_id, today);
    assert false, 'Accepted a reply for previous couple';
  exception when raise_exception then assert sqlerrm like 'Your connection%'; end;
  perform public.block_partner((public.couple_status()->>'couple_id')::uuid);
  invited := public.create_invite();
  perform set_config('request.jwt.claim.sub', alice::text, true);
  assert not public.join_couple(invited), 'Block failed';

  perform set_config('request.jwt.claim.sub', dee::text, true);
  perform public.set_profile('Dee');
  assert public.join_couple(invited);
  reset role;
  insert into auth.sessions(id, user_id, created_at, updated_at)
    values(sid, bo, now() - interval '20 minutes', now());
  set local role authenticated;
  perform set_config('request.jwt.claims', jsonb_build_object('sub', dee, 'session_id', sid)::text, true);
  begin
    perform public.delete_my_account();
    assert false, 'Mismatched session deleted user';
  exception when raise_exception then assert sqlerrm like 'Sign out and sign in%'; end;
  perform set_config('request.jwt.claim.sub', bo::text, true);
  perform set_config('request.jwt.claims', jsonb_build_object('sub', bo, 'session_id', sid)::text, true);
  begin
    perform public.delete_my_account();
    assert false, 'Old session deleted user';
  exception when raise_exception then assert sqlerrm like 'Sign out and sign in%'; end;
  reset role;
  update auth.sessions set created_at = now() where id = sid;
  set local role authenticated;
  perform public.delete_my_account();
  begin
    perform public.couple_status();
    assert false, 'Deleted account still had access';
  exception when raise_exception then assert sqlerrm like 'Please sign in again%'; end;
  reset role;
  assert not exists(select from auth.users where id = bo);
  perform set_config('request.jwt.claim.sub', dee::text, true);
  perform set_config('request.jwt.claims', jsonb_build_object('sub', dee)::text, true);
  set local role authenticated;
  assert public.couple_status()->>'couple_id' is null, 'Orphaned pair';
  reset role;
end;
$$;

rollback;
