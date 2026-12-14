begin;
set local plpgsql.check_asserts=on;
do $$
declare
  me uuid:=gen_random_uuid(); them uuid:=gen_random_uuid(); staff_id uuid:=gen_random_uuid();
  first_id uuid:=gen_random_uuid(); second_id uuid:=gen_random_uuid();
  session_id uuid:=gen_random_uuid(); ticket uuid; data jsonb; code text;
  card jsonb:='{"slug":"hello","locale":"en","title":"Welcome","kind":"event","body":"A small surprise","live":false}';
  pair1 uuid:=gen_random_uuid(); pair2 uuid:=gen_random_uuid();
begin
  insert into auth.users(id) values(me),(them),(staff_id),(first_id),(second_id);
  insert into auth.sessions(id,user_id,created_at) values(session_id,staff_id,now());
  insert into hugshuffle_private.staff values(staff_id,'owner');
  insert into hugshuffle_private.couples(id) values(pair1),(pair2);
  insert into hugshuffle_private.profiles(user_id,display_name,couple_id,seat,created_at) values
   (me,'Me',pair1,1,now()),(them,'Other',pair1,2,now()),(first_id,'One',pair2,1,now()-interval '2 days'),
   (second_id,'Two',pair2,2,now()-interval '2 days');
  insert into hugshuffle_private.xp_transactions(couple_id,day,reason,points)
    values(pair1,(now() at time zone 'UTC')::date,'daily',10),(pair2,(now() at time zone 'UTC')::date,'daily',10);
  insert into hugshuffle_private.xp_transactions(couple_id,day,reason,points)
    values(pair1,(now() at time zone 'UTC')::date,'remote',20);
  assert not has_function_privilege('anon','public.community_feed(text)','execute');
  assert not has_function_privilege('anon','public.export_my_data()','execute');
  assert not has_function_privilege('authenticated','hugshuffle_private.export_with_games()','execute');
  set local role authenticated;
  perform set_config('request.jwt.claim.sub',first_id::text,true);
  code:=public.friend_bonus()->>'code';
  perform set_config('request.jwt.claim.sub',me::text,true);
  data:=public.friend_bonus(code);
  assert (data->>'claimed')::boolean and jsonb_array_length(data->'rewards')=5;
  perform set_config('request.jwt.claims',jsonb_build_object('session_id',session_id,
    'user_metadata',jsonb_build_object('role','owner'),'aal','aal2')::text,true);
  begin perform public.staff_dashboard('overview'); assert false;
  exception when insufficient_privilege then null; end;
  assert not (public.friend_bonus(code)->>'claimed')::boolean;
  perform public.community_count('visit');
  assert jsonb_array_length(public.community_feed()->'activity')=0;
  perform public.community_consent(true);
  perform public.community_count('visit'); perform public.community_count('visit');
  assert jsonb_array_length(public.community_feed()->'activity')=1;
  perform public.community_consent(false);
  assert jsonb_array_length(public.community_feed()->'activity')=0;
  ticket:=public.community_request('support','Ticket message');
  assert jsonb_array_length(public.community_feed()->'requests')=1;
  assert public.export_my_data()->'requests'->0->>'message'='Ticket message';
  assert not (public.export_my_data()->'requests'->0 ? 'sender');
  perform set_config('request.jwt.claim.sub',them::text,true);
  assert jsonb_array_length(public.community_feed()->'requests')=0;
  assert jsonb_array_length(public.export_my_data()->'requests')=0;
  assert not (public.friend_bonus(code)->>'claimed')::boolean;
  perform set_config('request.jwt.claim.sub',staff_id::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('session_id',session_id,'aal','aal1')::text,true);
  begin perform public.staff_dashboard('overview'); assert false;
  exception when insufficient_privilege then null; end;
  perform set_config('request.jwt.claims',jsonb_build_object('session_id',session_id,'aal','aal2')::text,true);
  assert public.staff_dashboard('overview')->>'duty'='owner';
  data:=public.staff_dashboard('overview')->'data';
  assert (data->>'reveals_today')::int=(data->'week'->6->>'count')::int;
  assert (data->>'remote_7d')::int>=1;
  perform public.staff_save('catalog',card);
  assert not (public.seasonal_feed() @> '[{"slug":"hello"}]');
  select e into data from jsonb_array_elements(public.staff_dashboard('catalog')->'data') e
    where e->>'slug'='hello';
  perform public.staff_save('catalog',data||'{"live":true}');
  assert public.seasonal_feed() @> '[{"slug":"hello"}]';
  begin perform public.staff_save('catalog',data||'{"live":false}'); assert false;
  exception when raise_exception then assert sqlerrm like 'Refresh%'; end;
  perform public.staff_save('flags','{"feature":"activities","enabled":false}');
  assert not (public.seasonal_feed() @> '[{"slug":"hello"}]');
  select e into data from jsonb_array_elements(public.staff_dashboard('requests')->'data') e
    where e->>'id'=ticket::text;
  assert data->>'message'='Ticket message' and not data?'sender';
  perform public.staff_save('requests',data||'{"reply":"Thank you","status":"closed"}');
  assert jsonb_array_length(public.staff_dashboard('audit')->'data')>=5;
  reset role;
  update hugshuffle_private.staff set duty='editor' where account=staff_id;
  set local role authenticated;
  begin perform public.staff_dashboard('requests'); assert false;
  exception when insufficient_privilege then null; end;
  begin perform public.staff_save('flags','{"feature":"activities","enabled":true}'); assert false;
  exception when insufficient_privilege then null; end;
  reset role;
  update hugshuffle_private.staff set duty='support' where account=staff_id;
  set local role authenticated;
  assert public.staff_dashboard('requests')->>'duty'='support';
  begin perform public.staff_dashboard('catalog'); assert false;
  exception when insufficient_privilege then null; end;
  begin perform public.staff_dashboard('audit'); assert false;
  exception when insufficient_privilege then null; end;
  reset role;
  update auth.sessions set created_at=now()-interval '2 hours' where id=session_id;
  set local role authenticated;
  begin perform public.staff_dashboard('overview'); assert false;
  exception when insufficient_privilege then null; end;
  perform set_config('request.jwt.claim.sub',me::text,true);
  assert public.community_feed()->'requests'->0->>'reply'='Thank you';
end;
$$;
rollback;
