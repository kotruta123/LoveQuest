-- Requires migrations 001 to 003 and the same isolated auth fixture as couples.sql.
begin;
set local plpgsql.check_asserts=on;
do $$
declare
  a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); outsider uuid:=gen_random_uuid();
  invitation text; pair_id uuid; game_id uuid; card_id uuid; later uuid;
  snapshot jsonb; choice text; clue text; leader uuid; follower uuid;
begin
  insert into auth.users(id) values(a),(b),(outsider);
  assert not has_function_privilege('anon','public.distance_state(uuid)','execute');
  assert not has_table_privilege('authenticated','hugshuffle_private.game_moves','select');
  set local role authenticated;
  perform set_config('request.jwt.claim.sub',a::text,true);
  perform public.set_profile('A');
  invitation:=public.create_invite();
  perform set_config('request.jwt.claim.sub',b::text,true);
  perform public.set_profile('B');
  assert public.join_couple(invitation);
  pair_id:=(public.couple_status()->>'couple_id')::uuid;
  card_id:=public.send_postcard(pair_id,'hug','One hug');
  later:=public.send_postcard(pair_id,'letter','Surprise',now()+interval '1 day');
  perform public.send_postcard(pair_id,'trip','Reunion',null,now()+interval '1 month');
  assert jsonb_array_length(public.export_my_data()->'postcards')=3;
  perform set_config('request.jwt.claim.sub',a::text,true);
  assert jsonb_array_length(public.distance_state(pair_id)->'mail')=2;
  assert (public.distance_state(pair_id)->'mail')::text not like '%Surprise%';
  assert (public.export_my_data()->'postcards')::text not like '%Surprise%';
  perform public.react_postcard(pair_id,card_id,'❤️');
  begin perform public.react_postcard(pair_id,later,'❤️'); assert false;
    exception when raise_exception then assert sqlerrm like 'Message unavailable%'; end;
  begin perform public.remove_postcard(pair_id,card_id); assert false;
    exception when raise_exception then assert sqlerrm like 'You can only%'; end;
  perform set_config('request.jwt.claim.sub',outsider::text,true);
  begin perform public.distance_state(pair_id); assert false;
    exception when raise_exception then assert sqlerrm like 'Your connection%'; end;
  begin perform public.start_game(pair_id,0); assert false;
    exception when raise_exception then assert sqlerrm like 'Your connection%'; end;
  perform set_config('request.jwt.claim.sub',b::text,true);
  assert (public.distance_state(pair_id)->'mail')::text like '%❤️%';
  perform public.remove_postcard(pair_id,card_id);
  perform public.remove_postcard(pair_id,later);

  for mode_id in 0..19 loop
    -- Simulate elapsed time so the start guard still applies in production.
    reset role;
    update hugshuffle_private.game_sessions set started=now()-interval '1 hour' where couple_id=pair_id;
    set local role authenticated;
    perform set_config('request.jwt.claim.sub',a::text,true);
    game_id:=public.start_game(pair_id,mode_id);
    assert (public.distance_state(pair_id)->'game'->>'mode')::int=mode_id;
    for j in 0..5 loop
      leader:=case when j%2=0 then a else b end;
      follower:=case when j%2=0 then b else a end;
      perform set_config('request.jwt.claim.sub',leader::text,true);
      snapshot:=public.distance_state(pair_id)->'game';
      exit when snapshot='null'::jsonb;
      assert snapshot->>'solution' is null and (snapshot->>'turn')::int=j;
      choice:=case mode_id
       when 5 then 'lie' when 10 then '012' when 12 then 'drawing' when 15 then '10'
       when 17 then (select string_agg(v,E'\n') from jsonb_array_elements_text(snapshot->'opts') v)
       else coalesce(snapshot->'opts'->>0,'secret answer') end;
      clue:=case when mode_id=5 then E'truth\nlie\nanother' when mode_id=12 then '1,1;2,2'
       when mode_id in(6,9) then 'public clue' end;
      if mode_id=12 then
        begin perform public.play_turn(pair_id,game_id,j,choice,'301,12'); assert false;
          exception when raise_exception then assert sqlerrm='Invalid sketch.'; end;
        begin perform public.play_turn(pair_id,game_id,j,choice,'1,1;;3,5'); assert false;
          exception when raise_exception then assert sqlerrm='Invalid sketch.'; end;
      end if;
      perform public.play_turn(pair_id,game_id,j,choice,clue);
      if mode_id<>18 then
        begin perform public.play_turn(pair_id,game_id,j,'retry'); assert false;
          exception when raise_exception then assert sqlerrm like 'You already%'; end;
        perform set_config('request.jwt.claim.sub',follower::text,true);
        snapshot:=public.distance_state(pair_id)->'game';
        assert jsonb_array_length(snapshot->'results')=j and not (snapshot->>'played')::boolean;
        assert snapshot->>'answer' is null;
        if j=0 and mode_id in(4,6,8,9,11,13,14) then
          assert snapshot::text not like '%secret answer%';
          assert not exists(select from jsonb_array_elements(public.export_my_data()->'moves') as v where (v->>'mode')::int=mode_id);
        end if;
        if mode_id in(5,6,9,12) then assert snapshot->>'clue'=clue; end if;
        perform public.play_turn(pair_id,game_id,j,case when choice='secret answer' then 'my answer' else choice end);
      end if;
    end loop;
    snapshot:=public.distance_state(pair_id);
    assert snapshot->'game'='null'::jsonb;
    assert (snapshot->>'xp')::int=20;
    assert (snapshot->'history'->0->>'mode')::int=mode_id;
  end loop;
  assert jsonb_array_length(snapshot->'history')=12;
  perform public.disconnect_partner(pair_id);
  reset role;
  assert not exists(select from hugshuffle_private.postcards where couple_id=pair_id);
  assert not exists(select from hugshuffle_private.game_sessions where couple_id=pair_id);
end;
$$;
rollback;
