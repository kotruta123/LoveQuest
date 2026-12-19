// Guest activity rooms. Only bounded game data and a proposed UTC time enter
// this service. Never use a link, a name or a diary as a player credential.
const MINUTE = 60_000;
const ID = /^[a-f0-9]{32}$/;
const integer = (n, max) => Number.isInteger(n) && n >= 0 && n < max;
const random = () => crypto.getRandomValues(new Uint32Array(1))[0] % 65535;
const secret = () => crypto.randomUUID().replaceAll('-', '');
const fail = (status=400) => { throw new Response(null, {status}); };
const output = obj => Response.json(obj,{headers:{'cache-control':'no-store'}});
function cross(i) {
  return [0,1,2,3,4,5,6,7,8].reduce((mask,j) =>
    mask | ((Math.abs(i%3-j%3)+Math.abs(Math.floor(i/3)-Math.floor(j/3))<=1?1:0)<<j),0);
}
export function initial(game, seed) {
  if (!integer(game,6)) fail();
  let board = 511;
  for (let i=0;i<9;i++) if ((seed+1) & (1<<i)) board ^= cross(i);
  if (board===511) board ^= cross(4);
  return {game,seed,turn:0,count:0,done:false,tiles:[],board,berries:13+seed%5,
    path:[seed%16],last:-1};
}
const near = (i,j) => Math.abs(i%4-j%4)+Math.abs((i>>2)-(j>>2));
export function move(s, n) {
  if (s.done || !integer(n,64)) fail(409);
  switch (s.game) {
    case 0:
      if (n>=9) fail();
      s.board ^= cross(n);
      s.done = s.board===511;
      break;
    case 1:
      if (n<1 || n>3 || n>s.berries) fail();
      s.berries-=n;
      s.done=s.berries===0;
      break;
    case 2: {
      if (n>=16 || s.path.includes(n) || near(s.path.at(-1),n)!==1) fail();
      s.path.push(n);
      s.done=![n-4,n-1,n+1,n+4].some(v=> integer(v,16) && near(v,n)===1 && !s.path.includes(v));
      break;
    }
    case 3:
      if (n>=16 || s.tiles.includes(n)) fail();
      s.tiles.push(n);
      s.done=[0,5,11].every(k=>s.tiles.includes(((s.seed%16)+k*(1+2*((s.seed>>4)%8)))%16));
      break;
    case 4:
      if (n>=3) fail();
      s.tiles.push((s.seed+5*s.count+n*3)%14);
      s.done=s.tiles.length===6;
      break;
    case 5:
      if (s.tiles.some(t=>t%16===n%16)) fail();
      s.tiles.push(n);
      s.done=s.tiles.length===16;
      break;
  }
  s.count++;
  s.last=n;
  s.turn=1-s.turn;
}
const read = (db,id) => db.prepare('SELECT * FROM duo_rooms WHERE id=?').bind(id).first();
function view(row,s,who,now) {
  return output({id:row.id,rev:row.revision,me:who,joined:!!s.players[1],
    expires:row.expires,game:s.game,date:s.date,reactions:s.reactions,
    round:s.round,again:s.again,now});
}
export async function handle(req,db,now=Date.now()) {
  if(req.method!=='POST') fail(405);
  const origin=req.headers.get('origin');
  if(origin && origin!==new URL(req.url).origin) fail(403);
  if(!req.headers.get('content-type')?.startsWith('application/json') ||
    Number(req.headers.get('content-length'))>1024) fail(400);
  const reader=req.body?.getReader();
  if(!reader) fail();
  let raw='';
  for (;;) {
    const {value,done}=await reader.read();
    if(done) break;
    if(raw.length+value.length>1024) {await reader.cancel();fail(413);}
    raw+=String.fromCharCode(...value);
  }
  let b;
  try { b=JSON.parse(raw); } catch {fail();}
  if(!b || typeof b.token!=='string'||!ID.test(b.token)) fail();
  const {op,token}=b;
  if(op==='create'){
    const id=secret();
    const s={players:[token],opened:now,game:initial(b.game,random()),
      reactions:[null,null],date:null,round:0,again:null};
    const row={id,revision:0,expires:now+15*MINUTE};
    await db.prepare('DELETE FROM duo_rooms WHERE id IN (SELECT id FROM duo_rooms WHERE expires<=? LIMIT 100)').bind(now).run();
    const saved=await db.prepare('INSERT INTO duo_rooms (id,revision,data,expires) SELECT ?,0,?,? WHERE (SELECT count(*) FROM duo_rooms)<1000')
      .bind(id,JSON.stringify(s),row.expires).run();
    if(!saved.meta.changes) fail(429);
    return view(row,s,0,now);
  }
  if(typeof b.id!=='string' || !ID.test(b.id)) fail();
  for(let attempt=0;attempt<4;attempt++){
    const row=await read(db,b.id);
    if(!row || row.expires<=now) fail(404);
    const s=JSON.parse(row.data);
    let who=s.players.indexOf(token);
    if(op==='join'){
      if(who>=0) return view(row,s,who,now);
      if(s.players.length!==1) fail(404);
      s.players.push(token);
      who=1;
    }else {
      if(who<0) fail(404);
      if(op==='poll') return view(row,s,who,now);
      if(op==='close'){
        await db.prepare('DELETE FROM duo_rooms WHERE id=?').bind(row.id).run();
        return output({closed:true});
      }
      if(s.players.length!==2) fail(409);
      if(op==='move'){
        if(b.round!==s.round||b.count!==s.game.count||s.game.turn!==who) fail(409);
        move(s.game,b.value);
      } else if(op==='again'){
        if(!s.game.done || b.round!==s.round || !integer(b.value,6)) fail(409);
        if(s.again && s.again.from!==who && s.again.game===b.value){
          s.game=initial(b.value,random());
          s.game.turn=++s.round%2;
          s.again=null;
        }else s.again={from:who,game:b.value};
      } else if(op==='react'){
        if(!integer(b.value,4)) fail();
        if(now-(s.reactions[who]?.at??0)<1000) fail(429);
        s.reactions[who]={at:now,icon:b.value};
      } else if(op==='propose'){
        if(!Number.isSafeInteger(b.value)||b.value<=now||b.value>now+32*24*60*MINUTE) fail();
        if(s.date && s.date.time>now) fail(409);
        s.date={time:b.value,from:who,accepted:false};
      } else if(op==='accept'||op==='clear'){
        if(!s.date ||s.date.time!==b.value || b.rev!==row.revision) fail(409);
        if(op==='clear') s.date=null;
        else {
          if(who===s.date.from || s.date.time<=now) fail(409);
          s.date.accepted=true;
        }
      }else fail();
    }
    const until=Math.min(now+60*MINUTE,s.opened+120*MINUTE);
    const result=await db.prepare('UPDATE duo_rooms SET revision=revision+1,data=?,expires=? WHERE id=? AND revision=? AND expires>?')
      .bind(JSON.stringify(s),until,row.id,row.revision,now).run();
    if(result.meta.changes) return view({...row,revision:row.revision+1,expires:until},s,who,now);
  }
  fail(409);
}
export default {
  async fetch(req,env){
    const url=new URL(req.url);
    if(url.pathname!=='/api/duo') return env.ASSETS ? env.ASSETS.fetch(req) : new Response('HugShuffle',{status:404});
    try {return await handle(req,env.DB);} catch(e){
      return e instanceof Response? e:new Response(null,{status:503});
    }
  }
};
