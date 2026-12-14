// Both prompt parts come from server-owned dictionaries. Never interpolate user
// input, account details or authorization tokens into the provider's request.
const intents = {
  date: "Propose a free date with two simple steps.",
  remote: "Plan a playful date by video call.",
  challenge: "Suggest a five minute team challenge.",
  question: "Write two playful, open-ended conversation starters.",
  gift: "Suggest a thoughtful handmade gift from ordinary household items.",
  anniversary: "Plan an inexpensive anniversary evening.",
  vacation: "Outline a low-cost weekend getaway using no specific locations.",
  quiz: "Write three playful questions for a guess-your-partner quiz.",
  message: "Write a brief romantic message.",
  poem: "Write a short original love poem.",
  letter: "Draft a warm opening paragraph for a love letter.",
  story: "Start a short original story that two partners can continue.",
  adventure: "Give a two-step plan for a mini adventure.",
  rephrase: "Phrase a request for quiet time gently, in the first person.",
  appreciation: "Write a short example of expressing appreciation for kindness.",
  caption: "Write three short photo captions about a shared moment.",
  week: "Plan three tiny, different activities over one week.",
};
const styles = {
  cozy: "Warm and low-key.",
  playful: "Light and funny.",
  creative: "Unexpected and imaginative.",
};
const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-supabase-api-version",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Cache-Control": "no-store",
};
function reply(status, body) {
  return Response.json(body, {status, headers});
}
function settings(env) {
  let url;
  try { url = new URL(env.CUPID_CHAT_URL); } catch { return null; }
  if (url.protocol !== "https:" || url.username || url.password || url.search || url.hash ||
      !env.CUPID_PROVIDER_LABEL || !env.CUPID_MODEL || !env.CUPID_API_KEY ||
      !env.SUPABASE_URL || !env.SUPABASE_ANON_KEY || !env.SUPABASE_SERVICE_ROLE_KEY) return null;
  const limits = {
    free_limit: Number(env.CUPID_FREE_LIMIT ?? 0),
    plus_limit: Number(env.CUPID_PLUS_LIMIT),
    budget_cents: Number(env.CUPID_BUDGET_CENTS),
    cost_cents: Number(env.CUPID_COST_CENTS),
  };
  return Object.values(limits).every(Number.isSafeInteger) &&
      limits.free_limit >= 0 && limits.plus_limit >= limits.free_limit &&
      limits.plus_limit <= 1000 && limits.cost_cents > 0 &&
      limits.budget_cents >= limits.cost_cents && limits.budget_cents <= 1000000
    ? limits : null;
}

export async function handle(request, env, send = fetch) {
  if (request.method === "OPTIONS") return new Response(null, {status: 204, headers});
  if (request.method !== "POST") return reply(405, {error: "method"});
  const limits = settings(env);
  if (!limits) return reply(503, {error: "disabled"});
  const auth = request.headers.get("authorization");
  if (!auth || !/^Bearer [^\s]+$/i.test(auth)) return reply(401, {error: "login"});
  let body;
  try {
    if (Number(request.headers.get("content-length")) > 512) throw Error();
    const raw = await request.text();
    if (raw.length > 512) throw Error();
    body = JSON.parse(raw);
    if (!body || Object.keys(body).sort().join() !== "consent,intent,provider,style" ||
        body.consent !== true || body.provider !== env.CUPID_PROVIDER_LABEL ||
        typeof body.intent !== "string" || !Object.hasOwn(intents, body.intent) ||
        typeof body.style !== "string" || !Object.hasOwn(styles, body.style)) throw Error();
  } catch { return reply(400, {error: "consent_or_category"}); }

  try {
    const user = await send(env.SUPABASE_URL + "/auth/v1/user", {
      headers: {apikey: env.SUPABASE_ANON_KEY, authorization: auth},
      redirect: "error", signal: AbortSignal.timeout(5000)
    });
    if (!user.ok) return reply(401, {error: "login"});
    const actor = await user.json();
    if (!actor.id || actor.is_anonymous) return reply(401, {error: "login"});
    const key = env.SUPABASE_SERVICE_ROLE_KEY;
    const reservation = await send(env.SUPABASE_URL + "/rest/v1/rpc/reserve_cupid", {
      method: "POST", headers: {apikey: key, authorization: "Bearer " + key, "content-type":"application/json"},
      body: JSON.stringify({account_id: actor.id, ...limits}),
      redirect: "error", signal: AbortSignal.timeout(5000)
    });
    if (!reservation.ok) throw Error();
    const status = await reservation.json();
    if (status !== "allowed") {
      return reply(429, {error: ["wait","quota","unavailable"].includes(status) ? status : "paused"});
    }
    const response = await send(env.CUPID_CHAT_URL, {
      method: "POST", headers: {authorization:"Bearer " + env.CUPID_API_KEY, "content-type":"application/json"},
      redirect: "error", signal: AbortSignal.timeout(15000),
      body: JSON.stringify({
        model: env.CUPID_MODEL, max_tokens: 150,
        messages: [
          {role:"system",content:"Write a safe, optional idea for two adults. Friendly, inclusive, plain English. Stay under 75 words. No links, claims about people, diagnoses, intimate content, guilt, pressure, spying, financial advice, risky activities or treatment recommendations."},
          {role:"user",content:intents[body.intent] + " " + styles[body.style]},
        ]
      })
    });
    if (!response.ok) throw Error();
    const output = (await response.json()).choices?.[0]?.message?.content?.trim();
    if (!output || output.length > 900 || /https?:|www\./i.test(output)) throw Error();
    return reply(200, {text:output});
  } catch {
    // Do not leak access tokens, provider response bodies, or user identifiers.
    return reply(503, {error:"unavailable"});
  }
}
