import { test } from 'node:test';
import assert from 'node:assert/strict';
import { fixtures } from '../tool/room_fixture.mjs';
import worker, {initial, move, handle} from '../live/index.mjs';
function setup() {
  const {sql, DB}=fixtures();
  const run=async(b,now=Date.now(),origin='https://duo.test')=>{
    const request=new Request('https://duo.test/api/duo',{method:'POST',
      headers:{'Content-Type':'application/json',origin},body:JSON.stringify(b)});
    try {
      const res=await handle(request,DB,now);
      return await res.json();
    }catch(e){if(!(e instanceof Response)) throw e;return e.status}
  };
  return {sql,DB,run};
}
const token='a'.repeat(32), guest='b'.repeat(32), stranger='c'.repeat(32);
test('both players can complete each game with bounded, legal state',()=>{
  for(const game of [0,1,2,3,4,5]) {
    const s=initial(game,42);
    let n=0;
    const turns=[[0,1,3,5],[3,3,3,3,3],[9,8,4,0,1,2,3,7,11,15,14,13,12],[...Array(16).keys()],[0,1,2,0,0,1],[...Array(16).keys()].map(i=>i+16*(i%4))];
    for(const m of turns[game]){
      if(s.done)break;
      move(s,m);
      assert.equal(s.turn,++n%2);
    }
    assert.ok(s.done,'game '+game);
    assert.throws(()=>move(s,0));
  }
});
test('two slots, invitation race, no access by link after joining, stale turns and end',async()=>{
  const {run}=setup();
  const room=await run({op:'create',game:1,token});
  assert.ok(!JSON.stringify(room).includes(token));
  const id=room.id;
  const [a,b]=await Promise.all([guest,stranger].map(token=>run({id,op:'join',token})));
  assert.equal(a.me,1);assert.equal(b,404);
  assert.equal(await run({op:'poll',token:stranger,id}),404);
  const play={op:'move',token,id,round:0,count:0,value:1};
  assert.equal(await run({...play,token:guest}),409);
  const [m,r]=await Promise.all([run(play),run(play)]);
  assert.equal(m.game.count,1);assert.equal(r,409);
  assert.equal(await run({...play,token:guest,count:1,value:9}),400);
  assert.equal((await run({op:'close',id,token:guest})).closed,true);
  assert.equal(await run({op:'poll',token,id}),404);
});
test('expiring invitations, UTC plan and two-way consent, filtered reactions',async()=>{
  const {run,sql,DB}=setup();
  const t=Date.now();
  const {id}=await run({op:'create',token,game:2},t);
  assert.equal(await run({op:'poll',id,token},t+900000),404);
  await run({op:'join',id,token:guest},t+2);
  const value=t+7200000;
  const plan=await run({op:'propose',id,token,value});
  const accept={op:'accept',id,token,value,rev:plan.rev};
  assert.equal(await run(accept),409);
  assert.equal((await run({...accept,token:guest})).date.accepted,true);
  assert.equal(await run({op:'react',token,id,value:'a note'}),400);
  assert.equal((await run({op:'react',token,id,value:1})).reactions[0].icon,1);
  assert.equal(await run({op:'react',token,id,value:1}),429);
  assert.equal(await run({op:'close',token,id},t,'https://other.test'),403);
  assert.equal(await run({op:'poll',token,id},t+7210000),404);
  await run({op:'create',token,game:1},t+7210000);
  assert.equal(sql.prepare('SELECT count(*) AS n FROM duo_rooms').get().n,1);
  assert.equal((await worker.fetch(new Request('https://duo.test/api/duo'),{DB})).status,405);
});
test('new rounds require matching requests from two different players',async()=>{
  const {run}=setup();
  const {id}=await run({op:'create',token,game:4});
  await run({op:'join',token:guest,id});
  for(let count=0;count<6;count++)await run({op:'move',id,token:count%2?guest:token,count,value:1,round:0});
  const again={op:'again',token,id,value:2,round:0};
  assert.equal((await run(again)).round,0);
  assert.equal((await run(again)).round,0);
  const result=await run({...again,token:guest});
  assert.equal(result.round,1);
  assert.equal(result.game.game,2);
  assert.equal(result.game.turn,1);
});
test('four puzzle types, turn checks, draw and paired game selection',async()=>{
 const {run}=setup();
 const {id}=await run({op:'create',token,game:6});
 const two=await run({op:'join',id,token:guest});
 assert.equal(two.game.game,6);
 const ask=await run({op:'switch',value:8,id,token,round:0});
 assert.equal(ask.game.game,6);
 assert.equal(await run({op:'switch',value:8,id,token,round:0,accept:ask.offer.id}),409);
 const yes=await run({op:'switch',value:8,id,token:guest,round:0,accept:ask.offer.id});
 assert.equal(yes.game.game,8);assert.equal(yes.game.turn,1);assert.equal(yes.round,1);
 for(const seed of [2,3,184,333,65534]){
   const circle=initial(6,seed);
   for(const pos of [0,3,1,4,2])move(circle,pos);
   assert.equal(circle.done,true);assert.equal(circle.draw,false);
   const draw=initial(6,seed);
   for(const pos of [0,1,2,4,3,5,7,6,8])move(draw,pos);
   assert.ok(draw.draw&&draw.done);
   const slide=initial(7,seed);
   const path=seed%2?[3,6,7,8]:[5,8,7,4,5,8];
   for(const pos of path)move(slide,pos);
   assert.ok(slide.done);
   const code=initial(8,seed);
   for(let i=0;i<4;i++)move(code,(seed>>(2*i))&3);
   assert.ok(code.done);
   const petals=initial(9,seed);
   const pairs=Array.from({length:16},(_,x)=>x);
   const face=x=>(((x+seed%16)*[3,5,7,11][(seed>>4)%4])%16)>>1;
   pairs.sort((x,y)=>face(x)-face(y));
   for(const p of pairs)move(petals,p);
   assert.ok(petals.done);
 }
});
test('chat author controls, read receipts, latest 40 and per-message reactions',async()=>{
 const {run}=setup();const t=Date.now();
 const {id}=await run({op:'create',game:0,token,roomId:'e'.repeat(32)},t);
 await run({op:'join',id,token:guest},t);
 const v='Z'.repeat(100);
 const first=await run({op:'message',id,token,value:v},t);
 assert.equal(first.messages[0].value,v);assert.equal(first.read,0);
 const item=first.messages[0].id;
 for(const op of ['remove','edit'])assert.equal(await run({op,id,token:guest,value:v,item},t),403);
 assert.equal((await run({op:'edit',id,token,value:v,item},t)).messages[0].edited,true);
 assert.equal((await run({op:'star',id,token:guest,item,value:1},t)).messages[0].stars[1],1);
 const reply=await run({op:'message',id,token:guest,value:v,reply:item},t);
 assert.equal(reply.messages[1].reply,item);
 await run({op:'signals',token:guest,id,seq:1,read:item,typing:true,online:true},t);
 const a=await run({op:'poll',token,id},t+1);
 assert.equal(a.read,item);assert.ok(a.typing&&a.online);
 const b=await run({op:'poll',token,id},t+16800);
 assert.ok(!b.typing&&!b.online);assert.equal(b.expires,first.expires);
 await run({op:'signals',token:guest,id,seq:2},t+17000);
 assert.equal((await run({op:'poll',id,token},t+17001)).read,0);
 assert.equal(await run({op:'message',id,token,value:'plain text'},t+20000),400);
 for(let i=0;i<42;i++)await run({op:'message',id,token,value:v},t+21000+i*400);
 const z=await run({op:'poll',token,id},t+48000);
 assert.equal(z.messages.length,40);assert(!z.messages.some(m=>m.id===item));
 assert.equal((await run({op:'remove',token,id,item:z.messages[0].id},t+49000)).messages.length,39);
});
test('separate sharing, consent withdrawal wins over delayed locations',async()=>{
 const {run}=setup();const t=Date.now();
 const {id}=await run({op:'create',game:0,token},t);
 const paired=await run({op:'join',id,token:guest},t);
 assert.deepEqual(paired.positions,[null,null]);
 const v='B'.repeat(120);
 const pin=await run({op:'pin',value:v,token,id},t);
 assert.equal(await run({op:'unpin',id,item:pin.pins[0].id,token:guest},t),403);
 assert.equal((await run({op:'unpin',id,item:pin.pins[0].id,token},t)).pins.length,0);
 const loc={op:'locate',id,token,value:v,seq:1,until:t+899000};
 assert.equal(await run({...loc,until:t+900001},t),400);
 await run(loc,t);
 const poll=ms=>run({op:'poll',id,token:guest},t+ms);
 assert.equal((await poll(44000)).positions[0].value,v);
 assert.equal((await poll(45000)).positions[0],null);
 await run({...loc,seq:2},t+50000);
 await run({op:'stop',token,id,seq:4},t+52000);
 assert.equal(await run({...loc,seq:3},t+53000),409);
 assert.equal((await poll(53001)).positions[0],null);
 await run({...loc,seq:5},t+890000);
 assert.equal((await poll(899000)).positions[0],null);
});
test('profile operations use the platform identity and require same-origin writes',async()=>{
 const {DB}=fixtures();
 async function user(id,options,origin='https://duo.test'){
 const r=await worker.fetch(new Request('https://duo.test/api/account',{method:options?'POST':'GET',body:options?JSON.stringify(options):null,headers:{origin,'content-type':'application/json',...(id?{'oai-authenticated-user-id':id}:{})}}),{DB});
 return r.status===200?r.json():r.status;
 }
 const save={op:'save',locale:'ru',avatar:9,owner:'b'};
 assert.deepEqual(await user(''),{signedIn:false});
 assert.equal(await user('',save),401);
 assert.equal(await user('a',save,'https://outside.test'),403);
 await user('a',save);
 assert.equal((await user('a')).profile.avatar,9);
 assert.equal((await user('b')).profile,null);
 await user('a',{op:'delete'});assert.equal((await user('a')).profile,null);
});
