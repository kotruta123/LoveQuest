// Local SQLite adapter for the deployed Worker. Only synthetic test sessions
// use this in-memory database, which is discarded on process exit.
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {createInterface} from 'node:readline';
import {pathToFileURL} from 'node:url';
import worker from '../live/index.mjs';

export function fixtures(){
  const sql=new DatabaseSync(':memory:');
  sql.exec(readFileSync(new URL('../live/drizzle/0000_rooms.sql',import.meta.url),'utf8'));
  sql.exec(readFileSync(new URL('../live/drizzle/0001_profiles.sql',import.meta.url),'utf8'));
  const DB={prepare(q){return {bind(...args){
    const stmt=sql.prepare(q);
    return { first(){return stmt.get(...args)},run(){return {meta:stmt.run(...args)}} };
  }}}};
  return {sql, DB};
}
if(import.meta.url===pathToFileURL(process.argv[1]).href){
  const {DB}=fixtures();
  for await(const body of createInterface({input:process.stdin})){
    const req=new Request('https://localhost/api/duo',{method:'POST',body,headers:{'content-type':'application/json'}});
    const res=await worker.fetch(req,{DB});
    console.log(JSON.stringify([res.status,await res.text()]));
  }
}
