import { test } from "node:test";
import { strict as assert } from "node:assert";
import { generateKeyPairSync, verify } from "node:crypto";
import { dispatch } from "./worker.mjs";

const secret="q".repeat(40);
const {privateKey,publicKey}=generateKeyPairSync("rsa",{modulusLength:2048});
const env={SUPABASE_URL:"https://db.invalid",SUPABASE_SERVICE_ROLE_KEY:"server",
  FCM_CLIENT_EMAIL:"demo@example.invalid",FCM_PROJECT_ID:"example",
  FCM_PRIVATE_KEY:privateKey.export({type:"pkcs8",format:"pem"}),PUSH_CRON_SECRET:secret};
const request=(value=secret)=>new Request("https://api.invalid",{
  method:"POST",headers:{authorization:"Bearer "+value},body:'{"token":"forged","message":"text"}'});

test("only the scheduler can claim jobs",async()=>{
  const never=()=>assert.fail();
  assert.equal((await dispatch(request("wrong"),env,never)).status,401);
  assert.equal((await dispatch(request(),{...env,FCM_PRIVATE_KEY:""},never)).status,503);
  assert.equal((await dispatch(request(),env,async url=>{
    assert.ok(url.endsWith("/claim_partner_push"));
    return Response.json([]);
  })).status,204);
});

test("worker signs its assertion, sends only generic notices and retries transient failures",async()=>{
  const finished=[];
  const result=await dispatch(request(),env,async(url,{body,headers})=>{
    if(url.endsWith("/claim_partner_push"))
      return Response.json(["live","stale","service-outage"].map(token=>({id:token,lease:"lease",token})));
    if(url.includes("oauth2.googleapis.com")){
      const [header,claims,sig]=body.get("assertion").split(".");
      assert.ok(verify("RSA-SHA256",Buffer.from(header+"."+claims),publicKey,Buffer.from(sig,"base64url")));
      return Response.json({access_token:"test-access"});
    }
    if(url.includes("fcm.googleapis.com")){
      assert.equal(headers.Authorization,"Bearer test-access");
      const {message}=JSON.parse(body);
      assert.deepEqual(message.notification,{title:"HugShuffle",body:"A new update is waiting."});
      assert.equal(message.data,undefined);
      assert.ok(!body.includes("forged"));
      if(message.token==="live")return Response.json({});
      if(message.token==="stale")return Response.json({error:{details:[{errorCode:"UNREGISTERED"}]}},{status:404});
      return Response.json({error:{}},{status:503});
    }
    assert.ok(url.endsWith("/finish_partner_push"));
    finished.push(JSON.parse(body));
    return new Response(null,{status:204});
  });
  assert.equal(result.status,502);
  assert.deepEqual(finished.sort((a,b)=>a.job_id.localeCompare(b.job_id)),[
    {job_id:"live",lease_id:"lease",invalid_token:false},
    {job_id:"stale",lease_id:"lease",invalid_token:true},
  ]);
});
