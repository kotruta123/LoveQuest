begin;
set local plpgsql.check_asserts = on;
do $$
declare
  alice uuid := gen_random_uuid();
  bo uuid := gen_random_uuid();
  eve uuid := gen_random_uuid();
  owner_id uuid;
  other_id uuid;
  invite text;
  ident text;
  pair_id uuid;
  sku text := 'romantic_nights';
  ref text := gen_random_uuid()::text;
begin
  insert into auth.users(id) values(alice),(bo),(eve);
  assert not has_function_privilege('authenticated',
    'public.receive_purchase(text,text,uuid,text,timestamptz,boolean,timestamptz,text)','execute');
  assert not has_function_privilege('anon','public.pack_cards(text)','execute');
  assert not has_schema_privilege('authenticated','hugshuffle_private','usage');
  assert (select count(*) = 7 and min(jsonb_array_length(cards)) = 8
    from hugshuffle_private.pack_catalog);

  set local role authenticated;
  perform set_config('request.jwt.claim.sub',alice::text,true);
  perform public.set_profile('Alice');
  owner_id := (public.billing_status()->>'customer')::uuid;
  assert owner_id <> alice;
  assert (public.billing_status()->>'customer')::uuid = owner_id;
  begin
    perform public.pack_cards(sku);
    assert false;
  exception when raise_exception then assert sqlerrm = 'Pack access unavailable'; end;
  invite := public.create_invite();
  perform set_config('request.jwt.claim.sub',bo::text,true);
  perform public.set_profile('Bo');
  other_id := (public.billing_status()->>'customer')::uuid;
  assert other_id <> owner_id;
  assert public.join_couple(invite);
  pair_id := (public.couple_status()->>'couple_id')::uuid;

  set local role service_role;
  perform public.receive_purchase('apple', ref, owner_id, 'plus_annual', now()+interval '1 year', false, now(), ref||'initial');
  perform public.receive_purchase('apple', ref, owner_id, 'plus_annual', now()-interval '1 year', true, now(), ref||'initial');
  begin
    perform public.receive_purchase('apple', ref, other_id, 'plus_annual', now()+interval '1 year', false, now(), ref||'theft');
    assert false, 'Purchase reassigned';
  exception when raise_exception then assert sqlerrm like 'This purchase belongs%'; end;
  set local role authenticated;
  assert (public.billing_status()->>'premium')::boolean;
  assert public.billing_status()->>'own_until' is null;
  foreach ident in array array['romantic_nights','deep_conversations','long_distance',
    'funny_challenges','wedding_prep','travel_adventures','escape_rooms'] loop
    assert jsonb_array_length(public.pack_cards(ident)) = 8;
  end loop;
  perform set_config('request.jwt.claim.sub',eve::text,true);
  assert not (public.billing_status()->>'premium')::boolean;
  perform set_config('request.jwt.claim.sub',bo::text,true);
  perform public.disconnect_partner(pair_id);
  assert not (public.billing_status()->>'premium')::boolean;
  perform set_config('request.jwt.claim.sub',alice::text,true);
  assert (public.billing_status()->>'premium')::boolean;

  set local role service_role;
  perform public.receive_purchase('apple', ref, owner_id, 'plus_annual', now(), true, now()+interval '2s', ref||'refund');
  perform public.receive_purchase('apple', ref, owner_id, 'plus_annual', now()+interval '1 year', false, now()+interval '1s', ref||'late');
  perform public.receive_purchase('google', ref, owner_id, sku, null, false, now(), ref||'pack');
  set local role authenticated;
  assert not (public.billing_status()->>'premium')::boolean;
  assert public.billing_status()->'packs' ? sku;
  assert jsonb_array_length(public.pack_cards(sku)) = 8;
  set local role service_role;
  perform public.receive_purchase('google', ref, owner_id, sku, null, true, now(), ref||'reverse');
  perform public.receive_purchase('google', ref, owner_id, sku, null, false, now()-interval '1 day', ref||'stale');
  set local role authenticated;
  assert public.billing_status()->'packs' = '[]'::jsonb;
  begin
    perform public.pack_cards(sku);
    assert false;
  exception when raise_exception then assert sqlerrm = 'Pack access unavailable'; end;
end;
$$;
rollback;
