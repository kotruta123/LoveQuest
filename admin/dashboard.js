import {projectUrl, publishableKey} from './config.js';

const $ = selector => document.querySelector(selector);
const view = $('#view'), notice = $('#message'), editor = $('#editor');
const sections = {overview:'Overview', catalog:'Content', flags:'Features', requests:'Inbox', audit:'Audit log'};
const duties = {
  owner: Object.keys(sections),
  support: ['overview','requests'],
  editor: ['overview','catalog','flags']
};
const contentTypes = ['event','challenge','question','date','pack','campaign','promotion'];
const languages = ['en','es','pt','fr','de','it'];
const api = projectUrl.replace(/\/$/,'');
const configured = /^(https:\/\/[a-z0-9-]+\.supabase\.co|http:\/\/(localhost|127\.0\.0\.1):54321)$/.test(api)
  && isPublicKey(publishableKey);
function isPublicKey(value) {
  if(/^sb_publishable_[a-zA-Z0-9_-]+$/.test(value)) return true;
  try {
    const claims=JSON.parse(atob(value.split('.')[1].replaceAll('-','+').replaceAll('_','/')));
    return claims.role==='anon';
  } catch { return false; }
}
let token, factor, current, duty, timer, pending=false, page=0, version=0;

// Never interpolate response text into markup, attributes or URLs.
function el(tag, text, css) {
  const element=document.createElement(tag);
  if(text!==undefined) element.textContent=text;
  if(css) element.className=css;
  return element;
}
function row(...children) {
  const block=el('div',undefined,'row');
  block.append(...children);
  return block;
}
function control(text, fn, css) {
  const button=el('button', text, css);
  button.type='button';
  button.onclick=()=>{if(!pending) fn();};
  return button;
}
const date=value=>value ? new Date(value).toLocaleString() : 'Open';
const title=value=>value[0].toUpperCase()+value.slice(1);
const whenLocal=value=>{
  if(!value) return '';
  const stamp=new Date(value);
  return new Date(stamp.getTime()-stamp.getTimezoneOffset()*60000).toISOString().slice(0,16);
};
const describe=object=>Object.entries(object||{}).map(([k,v])=>title(k)+' '+v).join(' · ');

function reset(message) {
  const old=token;
  token=factor=duty=null;
  clearTimeout(timer);
  version++;
  pending=false;
  $('#signin').reset();
  $('#verify').reset();
  $('#secret').textContent='';
  $('#setup').hidden=$('#secret').hidden=$('#verify').hidden=$('nav').hidden=$('#exit').hidden=true;
  $('#login').hidden=false;
  $('#signin').hidden=!configured;
  $('#role').textContent='';
  $('nav').replaceChildren();
  editor.close();
  editor.replaceChildren();
  view.replaceChildren();
  notice.textContent=message || '';
  if(old) void request('/auth/v1/logout?scope=local',{},old).catch(()=>{});
}
async function request(path,body,auth=token) {
  const headers={'Content-Type':'application/json',apikey:publishableKey};
  if(auth) headers.Authorization='Bearer '+auth;
  const result=await fetch(api+path,{method:'POST',headers,body:JSON.stringify(body),
    cache:'no-store',credentials:'omit',redirect:'error',signal:AbortSignal.timeout(18000)});
  if(!result.ok) throw Object.assign(new Error(),{status:result.status});
  const text=await result.text();
  return text ? JSON.parse(text) : null;
}
async function action(work) {
  if(pending) return;
  pending=true;
  notice.textContent='';
  const start=version;
  try{ await work(start); }
  catch(error){
    if(start!==version) return;
    if(!duty || error.status===401 || error.status===403) {
      reset('Sign-in unavailable. Check your credentials, MFA and staff access.');
    } else {
      const message='Could not complete this request. Check your fields and refresh before retrying.';
      if(editor.open) editor.querySelector('[role=status]').textContent=message;
      else notice.textContent=message;
    }
  } finally { if(start===version) pending=false; }
}
$('#exit').onclick=()=>reset('Signed out.');
window.addEventListener('pagehide',()=>reset());
$('#signin').onsubmit=event=>{
  event.preventDefault();
  if(!configured)return;
  action(async start=>{
    const form=event.target;
    const body=Object.fromEntries(new FormData(form));
    form.reset();
    const auth=await request('/auth/v1/token?grant_type=password',body);
    if(start!==version) return;
    token=auth.access_token;
    timer=setTimeout(()=>reset('Session expired.'),55*60*1000);
    factor=auth.user.factors?.find(f=>f.status==='verified' && f.factor_type==='totp')?.id;
    form.hidden=true;
    $('#exit').hidden=false;
    if(!factor) {
      $('#setup').hidden=false;
      return;
    }
    if(!/^[a-f0-9-]{36}$/i.test(factor)) throw new Error();
    $('#verify').hidden=false;
    $('#verify input').focus();
  });
};
// The shared secret is displayed only during initial setup. Enrolling a
// factor grants no staff access. A database owner must separately allow it.
$('#enroll').onclick=()=>action(async start=>{
  const enrollment=await request('/auth/v1/factors',{factor_type:'totp',issuer:'HugShuffle'});
  if(start!==version)return;
  if(!/^[a-f0-9-]{36}$/i.test(enrollment.id) || !enrollment.totp?.secret) throw new Error();
  factor=enrollment.id;
  $('#secret').textContent='Add a time-based key to your authenticator and enter the code below. Keep this setup key private. '+enrollment.totp.secret;
  $('#setup').hidden=true;
  $('#secret').hidden=$('#verify').hidden=false;
  $('#verify input').focus();
});
$('#verify').onsubmit=event=>{
  event.preventDefault();
  action(async start=>{
    const code=event.target.elements.code.value;
    event.target.reset();
    const prefix='/auth/v1/factors/'+factor;
    const challenge=await request(prefix+'/challenge',{});
    if(start!==version) return;
    const auth=await request(prefix+'/verify',{challenge_id:challenge.id,code});
    if(start!==version) return;
    token=auth.access_token;
    if(!$('#secret').hidden) {
      reset('Authenticator verified. Ask the project owner to confirm staff access before signing in again.');
      return;
    }
    await load('overview',0,start);
  });
};
async function load(section,index,start) {
  const result=await request('/rest/v1/rpc/staff_dashboard',{section,page_index:index});
  if(start!==version)return;
  duty=result.duty;
  page=index;
  current=section;
  $('#role').textContent=title(duty);
  $('#login').hidden=true;
  $('nav').hidden=false;
  $('nav').replaceChildren(...duties[duty].map(key=>{
    const b=control(sections[key],()=>go(key));
    if(key===current) b.setAttribute('aria-current','page');
    return b;
  }));
  const box=el('div',undefined,'stack');
  const heading=row(el('h1',sections[current]),control('Refresh',()=>go(current,page)));
  box.append(heading);
  if(section==='overview') renderOverview(box,result.data);
  else renderList(box,result.data);
  view.replaceChildren(box);
}
function go(section,index=0){return action(start=>load(section,index,start));}
function renderOverview(box,data){
  const labels={accounts:'Accounts',profiles:'Profiles',pairs:'Connected couples',pairs_7d:'Pairs revealing this week',
    reveals_today:'Reveals today',subscribers:'Active buyers',published:'Published entries',open:'Unresolved requests'};
  const tiles=el('div',undefined,'tiles');
  for(const [key,label] of Object.entries(labels)){
    const tile=el('section',undefined,'paper');
    tile.append(el('strong',data[key]),el('div',label));
    tiles.append(tile);
  }
  const trend=el('section',undefined,'paper');
  trend.append(el('h2','Daily reveals'),el('p','Connected couples completing both answers · UTC'));
  const peak=Math.max(1,...data.week.map(x=>x.count));
  for(const item of data.week){
    const line=el('div',undefined,'bar');
    const progress=el('progress');
    progress.value=item.count;progress.max=peak;
    progress.setAttribute('aria-label',item.day);
    line.append(el('span',item.day.slice(5)),progress,el('b',item.count));
    trend.append(line);
  }
  const info=el('section',undefined,'paper');
  info.append(el('h2','Online activity'),
    el('p','Active subscriptions by store · '+(describe(data.billing)||'None')),
    el('p','Community analytics participants · '+data.opt_ins),
    el('p','Unique participants in 30 days · '+(describe(data.activity)||'No groups with five or more accounts.')),
    el('p','Includes current online accounts only. Local activities stay on each device.'));
  const activity=el('section',undefined,'paper');
  activity.append(el('h2','Membership and games'),
    el('p',data.accounts_7d+' accounts created in seven days · '+data.pending+' unexpired invitations'),
    el('p',data.remote_7d+' couples finished an online game in seven UTC days · '+data.packs+' active pack purchases'),
    el('p','Postcard table and indexes use '+data.storage+'.'));
  if(data.cupid) activity.append(el('p','Cupid this month · '+data.cupid.calls+
    ' requests · '+data.cupid.reserved_cents+' cents reserved, including attempts that failed.'));
  box.append(tiles,trend,info,activity);
}
function renderList(box,records){
  if(current==='catalog'){
    box.append(row(el('p','Translate an entry by reusing its slug in another language.'),
      control('Add content',()=>compose({}),'fill')));
  }
  if(current==='flags')box.append(el('p','These switches affect the community feed when members refresh.'));
  if(records.length===0)box.append(el('p','No entries on this page.'));
  for(const item of records.slice(0,50)){
    const card=el('article',undefined,'paper');
    if(current==='catalog'){
      const state=!item.live?'Draft':Date.parse(item.starts)>Date.now()?'Scheduled':
        Date.parse(item.ends)<=Date.now()?'Ended':'Published';
      card.append(row(el('small',item.kind+' · '+item.locale+' · '+item.slug),
        el('span',state,'chip')),el('h2',item.title),el('p',item.body,'copy'),
        row(el('span',date(item.starts)+' — '+date(item.ends),'quiet'),control('Edit',()=>compose(item))));
    }
    if(current==='flags'){
      const enabled=item.enabled;
      const line=row(el('h2',title(item.feature)),el('span',enabled?'On':'Off','chip'));
      if(duty==='owner')line.append(control(enabled?'Disable':'Enable',()=>{
        if(confirm('Change visibility for all users?'))save({...item,enabled:!enabled});
      }));
      card.append(line);
    }
    if(current==='requests'){
      card.append(row(el('small',item.topic+' · '+date(item.sent)),el('span',title(item.status),'chip')),
        el('p',item.message,'copy'),el('p',item.reply?'Team reply · '+item.reply:'No reply yet.','copy'),
        row(el('span','Ticket '+item.id.slice(0,8),'quiet'),control('Review',()=>compose(item))));
    }
    if(current==='audit'){
      card.append(row(el('small',date(item.at_time)),el('b',item.action+' · '+item.target)),
        el('p','Staff ID · '+(item.actor||'Removed account')));
    }
    box.append(card);
  }
  if(page || records.length>50){
    const nav=row();
    if(page)nav.append(control('Previous',()=>go(current,page-1)));
    nav.append(el('b','Page '+(page+1)));
    if(records.length>50)nav.append(control('Next',()=>go(current,page+1)));
    box.append(nav);
  }
}
function save(item){
  const section=current;
  action(async start=>{
    await request('/rest/v1/rpc/staff_save',{section,item});
    if(start!==version)return;
    editor.close();
    await load(section,0,start);
    if(start===version)notice.textContent='Saved.';
  });
}
function field(label,name,value,options){
  const group=el('label',label);
  const input=el(Array.isArray(options)?'select':options==='textarea'?'textarea':'input');
  input.name=name;
  if(Array.isArray(options)){
    for(const key of options)input.append(new Option(title(key),key));
  }else if(options==='textarea')input.rows=5;
  else if(options==='time')input.type='datetime-local';
  input.value=value??'';
  input.required=options!=='time'&&name!=='reply';
  if(name==='slug')input.pattern='[a-z][a-z0-9\\-]{1,59}';
  if(input.tagName!=='SELECT')input.maxLength=({title:80,slug:60,body:1200,reply:1400})[name]||60;
  group.append(input);
  return group;
}
function compose(item){
  const form=el('form');
  const ticket=current==='requests';
  if(ticket)form.append(el('p',item.message,'copy'),
    field('Status','status',item.status,['open','reviewing','closed']),
    field('Reply visible to the sender','reply',item.reply,'textarea'));
  else{
    const meta=el('div',undefined,'cols');
    if(!item.changed)meta.append(field('Slug','slug',''),field('Language','locale','en',languages));
    meta.append(field('Type','kind',item.kind||'question',contentTypes),
      field('Visibility','visibility',item.live?'published':'draft',['draft','published']));
    const dates=el('div',undefined,'cols');
    dates.append(field('Starts · local time','starts',whenLocal(item.starts),'time'),
      field('Ends · local time','ends',whenLocal(item.ends),'time'));
    form.append(meta,field('Title','title',item.title),field('Content','body',item.body,'textarea'),dates,
      el('p','Campaigns and promotions appear in the feed only. They do not change prices or grant access.'));
  }
  const feedback=el('p');feedback.setAttribute('role','status');
  form.append(feedback,row(control('Cancel',()=>editor.close()),el('button','Save','fill')));
  form.onsubmit=e=>{
    e.preventDefault();
    const values=Object.fromEntries(new FormData(form));
    if(!ticket){
      for(const key of ['starts','ends'])values[key]=values[key]?new Date(values[key]).toISOString():null;
      values.live=values.visibility==='published';
      if(values.starts&&values.ends&&values.starts>=values.ends){feedback.textContent='End time must be after start.';return;}
    }
    save({...item,...values});
  };
  editor.replaceChildren(el('h2',ticket?'Review request':item.slug||'New entry'),form);
  editor.showModal();
}
if(configured)$('#signin').hidden=false;
else $('#hint').textContent='This console is offline. Configure the public Supabase URL and publishable key as described in ADMIN.md.';
