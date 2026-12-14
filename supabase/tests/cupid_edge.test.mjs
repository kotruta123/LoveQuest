import assert from 'node:assert/strict';
import test from 'node:test';
import {handle} from '../functions/cupid/handler.mjs';
const env = {
  CUPID_CHAT_URL:"https://example.invalid/api/chat/completions", CUPID_PROVIDER_LABEL:"SAMPLE",
  CUPID_API_KEY:"test-provider",CUPID_MODEL:"test-model",CUPID_PLUS_LIMIT:"12",
  CUPID_BUDGET_CENTS:"500",CUPID_COST_CENTS:"10",SUPABASE_URL:"https://db.invalid",
  SUPABASE_ANON_KEY:"public-test", SUPABASE_SERVICE_ROLE_KEY:"mock-service-role"
};
const valid={consent:true,provider:"SAMPLE",intent:"quiz",style:"cozy"};
const req = (changes={})=>new Request('https://example.invalid/',{
  method:'POST',headers:{authorization:'Bearer simulated-token'},body:JSON.stringify({...valid,...changes})
});
test('disabled configuration, restricted categories and explicit consent',async()=>{
  let requests=0;
  const send = ()=>{requests++;throw Error()};
  for(const change of [{consent:false},{intent:'constructor'},{style:['cozy']},{draft:'test'},{provider:'another'}]){
    assert.equal((await handle(req(change),env,send)).status,400);
  }
  assert.equal((await handle(req(),{...env,CUPID_BUDGET_CENTS:'0'},send)).status,503);
  assert.equal(requests,0);
});
test('quota denial stops before inference',async()=>{
  const seen=[];
  const response = await handle(req(),env,async(url)=>{
    seen.push(url);
    return Response.json(seen.length===1?{id:'alice'}:'quota');
  });
  assert.equal(response.status,429);
  assert.equal(seen.length,2);
});
test('provider receives only fixed instructions and its own credentials',async()=>{
  const seen=[];
  const response = await handle(req(),env,async(url,opts)=>{
    seen.push({url,opts});
    return Response.json([{id:"alice"},"allowed",{choices:[{message:{content:"A quiz"}}]}][seen.length-1]);
  });
  assert.equal((await response.json()).text,'A quiz');
  assert.equal(JSON.parse(seen[1].opts.body).account_id,'alice');
  assert.equal(JSON.parse(seen[2].opts.body).max_tokens,150);
  assert.doesNotMatch(JSON.stringify(seen[2]),/alice|simulated-token|mock-service-role|public-test/);
});
