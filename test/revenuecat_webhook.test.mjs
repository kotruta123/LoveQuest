import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { test } from 'node:test';
import { handle, snapshot } from '../supabase/functions/revenuecat-webhook/handler.mjs';

const env = {
  SUPABASE_URL: 'https://test.invalid',
  SUPABASE_SERVICE_ROLE_KEY: 'placeholder',
  RC_WEBHOOK_SECRET: 'not-a-deployed-secret-'.repeat(2),
  RC_APPLE_APP_ID: 'test_apple',
  RC_GOOGLE_APP_ID: 'test_android',
  RC_ENVIRONMENT: 'SANDBOX',
};
const now = Date.now();
const initial = {
  type: 'INITIAL_PURCHASE', id: 'test-event', store: 'APP_STORE',
  product_id: 'plus_monthly', app_id: env.RC_APPLE_APP_ID, environment: 'SANDBOX',
  original_transaction_id: 'order-1', app_user_id: crypto.randomUUID(),
  event_timestamp_ms: now, expiration_at_ms: now+86400000,
};
const make = (event, auth = 'Bearer '+env.RC_WEBHOOK_SECRET) =>
  new Request('https://example.invalid', {method:'POST',headers:{authorization:auth},body:JSON.stringify({event})});

test('valid event sent once to private RPC with exact required parameters', async () => {
  let calls = 0;
  const response = await handle(make(initial),env,async (url, options)=>{
    calls++;
    assert.equal(url, env.SUPABASE_URL + '/rest/v1/rpc/receive_purchase');
    assert.equal(options.headers.apikey, env.SUPABASE_SERVICE_ROLE_KEY);
    assert.deepEqual(JSON.parse(options.body), {
      customer: initial.app_user_id, event_ref: 'test-event', store: 'apple',
      transaction_ref: 'order-1', observed_at: new Date(now).toISOString(),
      product: 'plus_monthly', is_revoked: false,
      expires: new Date(initial.expiration_at_ms).toISOString(),
    });
    return new Response(null,{status:204});
  });
  assert.equal(response.status,204);
  assert.equal(calls,1);
});
test('rejects missing auth, wrong app, excess size and invalid identifiers without a write',async()=>{
  let calls=0;
  const noWrite=async()=>{calls++;};
  for (const auth of ['', 'Bearer wrong', env.RC_WEBHOOK_SECRET]) {
    assert.equal((await handle(make(initial,auth),env,noWrite)).status,401);
  }
  for (const invalid of [{app_id:'bad'}, {app_user_id:'not-a-customer'}, {id:''},
    {original_transaction_id:null}, {event_timestamp_ms:now+86400000}, {expiration_at_ms:null}]) {
    assert.equal((await handle(make({...initial,...invalid}),env,noWrite)).status,400);
  }
  assert.equal((await handle(make({...initial,large:'a'.repeat(100001)}),env,noWrite)).status,413);
  assert.equal((await handle(make(initial),{...env,RC_ENVIRONMENT:'TESTING'},noWrite)).status,503);
  assert.equal(calls,0);
});
test('ignores sandbox in production and unrelated events, products and stores',()=>{
  for(const changes of [{store:'OTHER'}, {environment:'PRODUCTION'}, {type:'TRANSFER'},
    {product_id:'free'}, {product_id:'plus_monthly:extra'}, {type:'TEST'},
    {type:'NON_RENEWING_PURCHASE'}, {product_id:'escape_rooms'}]){
    assert.equal(snapshot({...initial,...changes},env),null);
  }
});
test('handles renewal, nonrenewal, grace periods, expiry and refunds',()=>{
  const next=(props)=>snapshot({...initial,...props},env);
  const cancel=next({type:'CANCELLATION',cancel_reason:'UNSUBSCRIBE'});
  assert.equal(cancel.is_revoked,false);
  assert.equal(cancel.expires,new Date(initial.expiration_at_ms).toISOString());
  assert.equal(next({type:'CANCELLATION',cancel_reason:'CUSTOMER_SUPPORT'}).is_revoked,true);
  assert.equal(next({type:'EXPIRATION'}).is_revoked,true);
  assert.equal(next({type:'REFUND_REVERSED'}).is_revoked,false);
  const grace=now+864000000;
  assert.equal(next({type:'BILLING_ISSUE',grace_period_expiration_at_ms:grace}).expires,new Date(grace).toISOString());
  assert.equal(next({type:'RENEWAL',store:'PLAY_STORE',app_id:env.RC_GOOGLE_APP_ID,
    product_id:'plus_annual:basic'}).product,'plus_annual');
});
test('database pack catalog, Flutter listings and worker agree on all SKUs', async()=>{
  const migration=await readFile(new URL('../supabase/migrations/20261213000400_billing.sql', import.meta.url),'utf8');
  const flutter=await readFile(new URL('../lib/billing.dart', import.meta.url),'utf8');
  const decks=JSON.parse(migration.split('$decks$')[1]);
  assert.equal(Object.keys(decks).length,7);
  for (const [product_id,cards] of Object.entries(decks)) {
    assert.ok(flutter.includes("'"+product_id+"'"));
    assert.equal(cards.length,8);
    for(const c of cards) assert.ok([2,4].includes(c.length) && c.every(v=>typeof v==='string' && v.trim()));
    const event={...initial,product_id,type:'NON_RENEWING_PURCHASE',expiration_at_ms:null};
    assert.equal(snapshot(event,env).expires,null);
    assert.equal(snapshot({...event,type:'CANCELLATION'},env).is_revoked,true);
    assert.equal(snapshot({...event,type:'REFUND_REVERSED'},env).is_revoked,false);
  }
});
test('delivery failures return retryable responses without revealing details',async()=>{
  for (const send of [async()=>{throw Error('private');},async()=>new Response('private',{status:500})]){
    const response=await handle(make(initial),env,send);
    assert.equal(response.status,503);
    assert.equal(await response.text(),'');
  }
});
