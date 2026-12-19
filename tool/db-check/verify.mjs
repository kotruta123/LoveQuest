// Only target our own private Unix socket. Never use a configured project URL.
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, readdirSync, rmSync } from 'node:fs';
import pg from 'pg';

const root = new URL('../../supabase/', import.meta.url);
const temp = mkdtempSync('/tmp/hugshuffle-pg-');
const data = temp + '/data';
const port = 55437;
const connections = [];

async function connect() {
  const db = new pg.Client({
    user: 'postgres', database: 'postgres', host: temp, port, ssl: false,
    connectionTimeoutMillis: 5000, statement_timeout: 15000,
  });
  await db.connect();
  connections.push(db);
  return db;
}

async function player(index) {
  const db = await connect();
  const id = randomUUID();
  await db.query('insert into auth.users(id) values($1)', [id]);
  await db.query('set role authenticated');
  await db.query("select set_config('request.jwt.claim.sub',$1,false)", [id]);
  await db.query('select public.set_profile($1)', ['User ' + index]);
  return async (sql, params = []) =>
    (await db.query('select public.' + sql + ' as response', params)).rows[0].response;
}

async function checkConcurrency() {
  const [a, ...others] = await Promise.all(Array.from({length: 5}, (_, i) => player(i)));
  const invite = await a('create_invite()');
  const matches = await Promise.all(others.map(f => f('join_couple($1)', [invite])));
  assert.equal(matches.filter(Boolean).length, 1);
  const b = others[matches.indexOf(true)];
  console.log('PASS concurrent joins');

  const {couple_id, day, question_id} = await a('couple_status()');
  const submit = (f, msg) => f('submit_answer($1,$2,$3,$4)', [question_id, msg, couple_id, day]);
  await Promise.all([submit(a, 'message A'), submit(b, 'message B')]);
  const sa = await a('couple_status()');
  const sb = await b('couple_status()');
  assert.equal(sa.xp, 10);
  assert.equal(sb.xp, 10);
  assert.equal(sa.partner_answer, 'message B');
  assert.equal(sb.partner_answer, 'message A');
  console.log('PASS concurrent answers and single XP award');

  const propose = (f, card) => f("change_pocket_date($1,'invite',null,null,$2)", [couple_id, card]);
  const invitations = await Promise.allSettled([propose(a, 3), propose(b, 12)]);
  assert.equal(invitations.filter(i => i.status === 'fulfilled').length, 1);
  const room = (await a('distance_state($1)', [couple_id])).pocket;
  const guest = room.host ? b : a;
  await guest("change_pocket_date($1,'join',$2,-1)", [couple_id, room.id]);
  for (let i = 0; i < 4; i++) {
    await Promise.all([a, b].map(f => f("change_pocket_date($1,'ready',$2,$3)", [couple_id, room.id, i])));
    for (const f of [a, b]) {
      const r = (await f('distance_state($1)', [couple_id])).pocket;
      assert.equal(r.step, i + 1);
      assert.equal(r.ready, false);
    }
  }
  console.log('PASS competing date invitations and simultaneous step advances');

  const outs = await Promise.allSettled([a, b].map(f => f('disconnect_partner($1)', [couple_id])));
  assert.equal(outs.filter(o => o.status === 'fulfilled').length, 1);
  for (const f of [a, b]) assert.equal((await f('couple_status()')).couple_id, null);
  console.log('PASS concurrent disconnects');
}

let running = false;
try {
  execFileSync('initdb', ['-D', data, '-U', 'postgres', '-A', 'trust', '--no-locale', '-E', 'UTF8']);
  execFileSync('pg_ctl', ['-D', data, '-l', temp + '/server.log',
    '-o', `-k ${temp} -p ${port} -h ''`, '-w', 'start']);
  running = true;
  const db = await connect();
  await db.query(readFileSync(new URL('auth-fixture.sql', import.meta.url), 'utf8'));
  for (const folder of ['migrations/', 'tests/']) {
    const dir = new URL(folder, root);
    for (const file of readdirSync(dir).sort().filter(f => f.endsWith('.sql'))) {
      await db.query(readFileSync(new URL(file, dir), 'utf8'));
      console.log('PASS', file);
    }
  }
  await checkConcurrency();
} finally {
  await Promise.allSettled(connections.map(db => db.end()));
  if (running) execFileSync('pg_ctl', ['-D', data, '-w', 'stop']);
  rmSync(temp, {recursive: true, force: true});
}
