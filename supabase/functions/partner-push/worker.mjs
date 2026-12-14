// Scheduled POST only. The caller cannot select recipients or customize payloads.
// Tokens, user IDs and provider diagnostics never appear in HTTP responses or logs.
const encoder = new TextEncoder();
const oauth = "https://oauth2.googleapis.com/token";

async function authorized(header, secret) {
  if (!header || !secret || secret.length < 32) return false;
  const digest = async s => new Uint8Array(await crypto.subtle.digest("SHA-256",encoder.encode(s)));
  const [a, b] = await Promise.all([digest(header),digest("Bearer " + secret)]);
  let diff=0;
  for (let i=0; i<a.length; i++) diff |= a[i]^b[i];
  return diff===0;
}

const b64url = b => btoa(String.fromCharCode(...b))
  .replaceAll("+","-").replaceAll("/","_").replaceAll("=","");
const segment = v => b64url(encoder.encode(JSON.stringify(v)));

async function exchange(env, post) {
  const pem = env.FCM_PRIVATE_KEY.replaceAll("\\n","\n")
    .replace(/-----[A-Z ]+-----|\s/g,"");
  const bytes = Uint8Array.from(atob(pem), c=>c.charCodeAt(0));
  const key = await crypto.subtle.importKey("pkcs8",bytes,
    {name:"RSASSA-PKCS1-v1_5",hash:"SHA-256"},false,["sign"]);
  const now = Math.floor(Date.now()/1000);
  const claims = {iss:env.FCM_CLIENT_EMAIL, scope:"https://www.googleapis.com/auth/firebase.messaging",
                  aud:oauth, iat:now, exp:now+600};
  const unsigned=segment({alg:"RS256",typ:"JWT"})+"."+segment(claims);
  const signature=await crypto.subtle.sign("RSASSA-PKCS1-v1_5",key,encoder.encode(unsigned));
  const response=await post(oauth,{
    "Content-Type":"application/x-www-form-urlencoded",
  },new URLSearchParams({
    grant_type:"urn:ietf:params:oauth:grant-type:jwt-bearer",
    assertion:unsigned+"."+b64url(new Uint8Array(signature)),
  }));
  if (!response.ok) throw Error();
  const {access_token}=await response.json();
  if (!access_token) throw Error();
  return access_token;
}

export async function dispatch(request,env,send=fetch) {
  if(request.method!=="POST") return new Response(null,{status:405});
  if(!await authorized(request.headers.get("authorization"),env.PUSH_CRON_SECRET))
    return new Response(null,{status:401});
  if(!env.SUPABASE_URL || !env.SUPABASE_SERVICE_ROLE_KEY ||
     !env.FCM_CLIENT_EMAIL || !env.FCM_PRIVATE_KEY ||
     !/^[a-z0-9-]{4,60}$/.test(env.FCM_PROJECT_ID??""))
    return new Response(null,{status:503});

  const post=(url,headers,body)=>send(url,{method:"POST",redirect:"error",headers,body,
    signal:AbortSignal.timeout(7000)});
  const rpc=async(name,args)=>{
    const secret=env.SUPABASE_SERVICE_ROLE_KEY;
    const r=await post(env.SUPABASE_URL+"/rest/v1/rpc/"+name,{
      "Content-Type":"application/json", apikey:secret, Authorization:"Bearer "+secret,
    },JSON.stringify(args));
    if(!r.ok)throw Error();
    return r;
  };
  try {
    const jobs=await (await rpc("claim_partner_push",{})).json();
    if(!jobs.length)return new Response(null,{status:204});
    const access=await exchange(env,post);
    const url="https://fcm.googleapis.com/v1/projects/"+env.FCM_PROJECT_ID+"/messages:send";
    const results=await Promise.allSettled(jobs.map(async({token,id,lease})=>{
      const message={
        token,
        notification:{title:"HugShuffle",body:"A new update is waiting."},
        android:{ttl:"300s",collapse_key:"hugshuffle"},
        apns:{headers:{"apns-expiration":String(Math.floor(Date.now()/1000)+300),
          "apns-collapse-id":"hugshuffle"}},
      };
      const response=await post(url,{
        "Content-Type":"application/json",Authorization:"Bearer "+access,
      },JSON.stringify({message}));
      if(!response.ok){
        const failure=await response.json();
        if(!failure.error?.details?.some(x=>x.errorCode==="UNREGISTERED")) throw Error();
      }
      await rpc("finish_partner_push",{job_id:id,lease_id:lease,invalid_token:!response.ok});
    }));
    return new Response(null,{status:results.some(r=>r.status==="rejected")?502:204});
  } catch {
    return new Response(null,{status:502});
  }
}
