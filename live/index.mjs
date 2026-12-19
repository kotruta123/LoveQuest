// Guest activity rooms. Only bounded game data, encrypted payloads and metadata enter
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
  if (!integer(game,10)) fail();
  let board = 511;
  for (let i=0;i<9;i++) if ((seed+1) & (1<<i)) board ^= cross(i);
  if (board===511) board ^= cross(4);
  return {game,seed,turn:0,count:0,done:false,tiles:[],board,berries:13+seed%5,
    path:[seed%16],last:-1,...(game===7?{tiles:seed%2?[1,2,3,5,0,6,4,7,8]:[1,2,3,4,0,8,7,6,5]}:{}),
    ...(game===9?{flips:[]}:{}),draw:false};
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
    case 6: {
      if(n>=9 || s.tiles.some(t=>t%9===n)) fail();
      s.tiles.push(n+s.turn*9);
      const win=['012','345','678','036','147','258','048','246']
        .some(line=>[...line].every(i=>s.tiles.includes(+i+s.turn*9)));
      s.draw=!win && s.tiles.length===9;
      s.done=win||s.draw;
      break;
    }
    case 7: {
      const gap=s.tiles.indexOf(0);
      if(n>=9 || Math.abs(n%3-gap%3)+Math.abs(Math.floor(n/3)-Math.floor(gap/3))!==1) fail();
      s.tiles[gap]=s.tiles[n]; s.tiles[n]=0;
      s.done=s.tiles.every((t,i)=>t===(i+1)%9);
      break;
    }
    case 8:
      if(n>=4) fail();
      s.hit=n===((s.seed >> (2*s.tiles.length))&3);if(s.hit)s.tiles.push(n);
      s.done=s.tiles.length===4;
      break;
    case 9: {
      if(s.flips.length===2)s.flips=[];
      if(n>=16 || s.tiles.includes(n) || s.flips.includes(n))fail();
      const face=x=>(((x+s.seed%16)*[3,5,7,11][(s.seed>>4)%4])%16)>>1;
      s.flips.push(n);
      if(s.flips.length===2 && face(s.flips[0])===face(n)){
        s.tiles.push(...s.flips);s.flips=[];
      }
      s.done=s.tiles.length===16;
      break;
    }
  }
  s.count++;
  s.last=n;
  s.turn=1-s.turn;
}
const read = (db,id) => db.prepare('SELECT * FROM duo_rooms WHERE id=?').bind(id).first();
// Only clients handle invitation secrets and plaintext. Keep transient signals
// out of game expiry decisions and drop stale positions on every response.
const blob=(v,limit=2100)=>typeof v==='string'&&v.length>=40&&v.length<=limit&&/^[a-zA-Z0-9+/]+={0,2}$/.test(v);
function social(s,now){
  s.messages??=[]; s.pins??=[]; s.serial??=0;
  s.activity??=[{},{}];s.positions??=[null,null];s.sequences??=[0,0];
  for(let i=0;i<2;i++){
    const pos=s.positions[i];
    if(pos && (pos.until<=now || now-pos.at>=45000))s.positions[i]=null;
  }
}
function interact(s,who,b,now) {
  const {op,value:v}=b;
  if(op==='signals'){
    const old=s.activity[who];
    if(!integer(b.seq,2147483647)|| b.seq<=(old.seq||0))fail(409);
    s.activity[who]={seq:b.seq,online:b.online===true?now:0,typing:b.typing===true?now:0,
      read:integer(b.read,s.serial+1)?b.read:0};
  }else if(op==='locate'||op==='stop'){
    if(!integer(b.seq,2147483647)||b.seq<=s.sequences[who])fail(409);
    s.sequences[who]=b.seq;
    if(op==='stop') s.positions[who]=null;
    else{
      if(!blob(v,360) || !Number.isSafeInteger(b.until) || b.until<=now || b.until>now+900000)fail();
      s.positions[who]={value:v,until:Math.min(b.until,s.positions[who]?.until??b.until),at:now};
    }
  }else if(op==='message'||op==='pin'){
    const pin=op==='pin',items=pin?s.pins:s.messages;
    if(!blob(v,pin?650:2100))fail();
    if(items.some(m=>m.by===who&&now-m.at<300))fail(429);
    const reply=pin?0:(b.reply??0);
    if(reply!==0&&!items.some(m=>m.id===reply))fail(409);
    items.push({id:++s.serial,by:who,value:v,at:now,reply,stars:[null,null]});
    if(items.length>(pin?20:40))items.shift();
  }else if(['remove','unpin','edit','star'].includes(op)){
    const items=op==='unpin'?s.pins:s.messages;
    const index=items.findIndex(m=>m.id===b.item);
    if(index<0)fail(409);
    const item=items[index];
    if(op==='star'){
      if(!integer(v,5))fail();
      item.stars[who]=v===4?null:v;
    }else{
      if(item.by!==who)fail(403);
      if(op==='edit'){
        if(!blob(v))fail();
        item.value=v;item.edited=true;
      }else items.splice(index,1);
    }
  }else if(op==='switch'){
    if(!integer(v,10)||b.round!==s.round)fail(409);
    if(s.offer && s.offer.by!==who && s.offer.game===v && b.accept===s.offer.id){
      s.game=initial(v,random());s.game.turn=++s.round%2;s.again=null;s.offer=null;
    }else if(b.accept!=null)fail(409);
    else s.offer={id:++s.serial,by:who,game:v};
  }else if(op==='decline'){
    if(!s.offer||b.item!==s.offer.id)fail(409);
    s.offer=null;
  }else fail();
}
function view(row,s,who,now) {
  social(s,now);
  const other=s.activity[1-who];
  return output({id:row.id,rev:row.revision,me:who,joined:!!s.players[1],
    expires:row.expires,game:s.game,date:s.date,reactions:s.reactions,
    round:s.round,again:s.again,now,messages:s.messages,pins:s.pins,positions:s.positions,
    offer:s.offer,online:!!other.online && now-other.online<16000,
    typing:!!other.typing && now-other.typing<6500,read:other.read||0});
}
export async function handle(req,db,now=Date.now()) {
  if(req.method!=='POST') fail(405);
  const origin=req.headers.get('origin');
  if(origin && origin!==new URL(req.url).origin) fail(403);
  if(!req.headers.get('content-type')?.startsWith('application/json') ||
    Number(req.headers.get('content-length'))>3100) fail(400);
  const reader=req.body?.getReader();
  if(!reader) fail();
  let raw='';
  for (;;) {
    const {value,done}=await reader.read();
    if(done) break;
    if(raw.length+value.length>3100) {await reader.cancel();fail(413);}
    raw+=String.fromCharCode(...value);
  }
  let b;
  try { b=JSON.parse(raw); } catch {fail();}
  if(!b || typeof b.token!=='string'||!ID.test(b.token)) fail();
  const {op,token}=b;
  if(op==='create'){
    if(b.roomId!==undefined && (typeof b.roomId!=='string'|| !ID.test(b.roomId)))fail();
    const id=b.roomId??secret();
    const s={players:[token],opened:now,game:initial(b.game,random()),
      reactions:[null,null],date:null,round:0,again:null};
    const row={id,revision:0,expires:now+15*MINUTE};
    await db.prepare('DELETE FROM duo_rooms WHERE id IN (SELECT id FROM duo_rooms WHERE expires<=? LIMIT 100)').bind(now).run();
    const saved=await db.prepare('INSERT OR IGNORE INTO duo_rooms (id,revision,data,expires) SELECT ?,0,?,? WHERE (SELECT count(*) FROM duo_rooms)<1000')
      .bind(id,JSON.stringify(s),row.expires).run();
    if(!saved.meta.changes) fail(429);
    return view(row,s,0,now);
  }
  if(typeof b.id!=='string' || !ID.test(b.id)) fail();
  for(let attempt=0;attempt<4;attempt++){
    const row=await read(db,b.id);
    if(!row || row.expires<=now) fail(404);
    const s=JSON.parse(row.data);
    social(s,now);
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
        if(!s.game.done || b.round!==s.round || !integer(b.value,10)) fail(409);
        if(s.again && s.again.from!==who && s.again.game===b.value){
          s.game=initial(b.value,random());
          s.game.turn=++s.round%2;
          s.again=null;s.offer=null;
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
      }else interact(s,who,b,now);
    }
    const until=['signals','locate','stop'].includes(op)?row.expires:Math.min(now+60*MINUTE,s.opened+120*MINUTE);
    const result=await db.prepare('UPDATE duo_rooms SET revision=revision+1,data=?,expires=? WHERE id=? AND revision=? AND expires>?')
      .bind(JSON.stringify(s),until,row.id,row.revision,now).run();
    if(result.meta.changes) return view({...row,revision:row.revision+1,expires:until},s,who,now);
  }
  fail(409);
}
// Sites dispatch authenticates the browser. Client input never selects an owner.
export async function account(req,db) {
  const user=req.headers.get('oai-authenticated-user-id');
  if(req.method==='GET'){
    if(!user)return output({signedIn:false});
    const profile=await db.prepare('SELECT avatar,locale FROM site_profiles WHERE owner=?').bind(user).first();
    return output({signedIn:true,profile:profile??null});
  }
  if(!user)fail(401);
  if(req.method!=='POST'||req.headers.get('origin')!==new URL(req.url).origin ||
    req.headers.get('content-type')!=='application/json'||Number(req.headers.get('content-length'))>256)fail(403);
  let b;try{b=await req.json()}catch{fail()}
  if(b?.op==='delete'){
    await db.prepare('DELETE FROM site_profiles WHERE owner=?').bind(user).run();
  }else if(b?.op==='save' && integer(b.avatar,12)&&['en','pt','es','it','fr','de','ro','ru'].includes(b.locale)){
    await db.prepare('INSERT OR REPLACE INTO site_profiles (owner,avatar,locale) VALUES (?,?,?)').bind(user,b.avatar,b.locale).run();
  }else fail();
  return output({saved:true});
}
export default {
  async fetch(req,env){
    const url=new URL(req.url);
    if(url.pathname==='/api/account') {try{return await account(req,env.DB)}catch(e){return e instanceof Response?e:new Response(null,{status:503})}}
    if(url.pathname!=='/api/duo') return env.ASSETS ? env.ASSETS.fetch(req) : new Response('HugShuffle',{status:404});
    try {return await handle(req,env.DB);} catch(e){
      return e instanceof Response? e:new Response(null,{status:503});
    }
  }
};
