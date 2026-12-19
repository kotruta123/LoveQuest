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
