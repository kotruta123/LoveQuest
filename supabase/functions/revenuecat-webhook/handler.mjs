// RevenueCat verifies the store receipt. This endpoint accepts only its
// configured webhook identity. Neither receipt data nor client claims are trusted.
const packs = new Set([
  "romantic_nights", "deep_conversations", "long_distance",
  "funny_challenges", "wedding_prep", "travel_adventures", "escape_rooms",
]);
const plans = new Set(["plus_monthly", "plus_annual"]);
const uuid = /^[a-f0-9]{8}-(?:[a-f0-9]{4}-){3}[a-f0-9]{12}$/i;
const nonempty = v => typeof v === "string" && v.length <= 512 && v.trim().length > 0;
const timestamp = t => Number.isSafeInteger(t) && t > 0 && t < 8640000000000000;

async function matches(value, expected) {
  if (!value || !expected || expected.length < 32) return false;
  const hash = async text => new Uint8Array(await crypto.subtle.digest(
    "SHA-256", new TextEncoder().encode(text)));
  const [a,b] = await Promise.all([hash(value), hash("Bearer " + expected)]);
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a[i] ^ b[i];
  return diff === 0;
}

// Map a provider-authenticated event to one authoritative snapshot. Timestamps
// come from the provider rather than delivery order. A cancellation of renewal
// does not terminate the remaining paid period.
export function snapshot(e, env) {
  if (!e || !nonempty(e.type)) throw Error();
  if (e.type === "TEST") return null;
  const apple = e.store === "APP_STORE";
  if (!apple && e.store !== "PLAY_STORE") return null;
  if (e.environment !== (env.RC_ENVIRONMENT || "PRODUCTION")) return null;
  if (!nonempty(e.app_id) || e.app_id !== (apple ? env.RC_APPLE_APP_ID : env.RC_GOOGLE_APP_ID)) {
    throw Error();
  }
  if (!nonempty(e.product_id)) throw Error();
  // Google subscriptions may have a base-plan suffix. Do not accidentally
  // map another iOS product or a one-time purchase to a recognized SKU.
  const [product, basePlan, ...more] = e.product_id.split(":");
  if (basePlan !== undefined &&
      (apple || !plans.has(product) || !nonempty(basePlan) || more.length)) return null;
  if (!plans.has(product) && !packs.has(product)) return null;
  const pack = packs.has(product);
  const allowed = pack
    ? ["NON_RENEWING_PURCHASE", "CANCELLATION", "REFUND_REVERSED"]
    : ["INITIAL_PURCHASE", "RENEWAL", "CANCELLATION", "UNCANCELLATION",
      "EXPIRATION", "BILLING_ISSUE", "SUBSCRIPTION_EXTENDED", "REFUND_REVERSED"];
  if (!allowed.includes(e.type)) return null;
  if (!nonempty(e.app_user_id) || !uuid.test(e.app_user_id) ||
      !nonempty(e.original_transaction_id) || !nonempty(e.id) ||
      !timestamp(e.event_timestamp_ms) || e.event_timestamp_ms > Date.now() + 300000) {
    throw Error();
  }
  const revoked = e.type === "EXPIRATION" ||
    (e.type === "CANCELLATION" && (pack || e.cancel_reason === "CUSTOMER_SUPPORT"));
  let expires = e.expiration_at_ms;
  if (!pack && !revoked) {
    if (!timestamp(expires)) throw Error();
    if (timestamp(e.grace_period_expiration_at_ms)) {
      expires = Math.max(expires, e.grace_period_expiration_at_ms);
    }
  }
  return {
    store: apple ? "apple" : "google",
    transaction_ref: e.original_transaction_id,
    customer: e.app_user_id,
    product,
    expires: pack ? null : new Date(revoked ? e.event_timestamp_ms : expires).toISOString(),
    is_revoked: revoked,
    observed_at: new Date(e.event_timestamp_ms).toISOString(),
    event_ref: e.id,
  };
}

const result = status => new Response(null, {status});
export async function handle(req, env, send = fetch) {
  if (req.method !== "POST") return result(405);
  if (!env.SUPABASE_URL || !env.SUPABASE_SERVICE_ROLE_KEY || !env.RC_WEBHOOK_SECRET ||
      !(env.RC_APPLE_APP_ID || env.RC_GOOGLE_APP_ID) ||
      !["SANDBOX", "PRODUCTION"].includes(env.RC_ENVIRONMENT || "PRODUCTION")) return result(503);
  if (!await matches(req.headers.get("authorization"), env.RC_WEBHOOK_SECRET)) return result(401);
  let payload;
  try {
    const reader = req.body?.getReader();
    if (!reader) return result(400);
    const decoder = new TextDecoder("utf-8", { fatal: true });
    let body = "", size = 0;
    for (;;) {
      const {done, value} = await reader.read();
      if (done) break;
      size += value.length;
      if (size > 100000) {
        await reader.cancel();
        return result(413);
      }
      body += decoder.decode(value, {stream:true});
    }
    body += decoder.decode();
    payload = snapshot(JSON.parse(body).event, env);
  } catch {
    return result(400);
  }
  if (!payload) return result(204);
  const key = env.SUPABASE_SERVICE_ROLE_KEY;
  try {
    const res = await send(env.SUPABASE_URL + "/rest/v1/rpc/receive_purchase", {
      method: "POST",
      headers: {apikey: key, authorization: "Bearer " + key, "content-type": "application/json"},
      body: JSON.stringify(payload),
      signal: AbortSignal.timeout(8000),
    });
    // Ask RevenueCat to retry transient failures. Never return database details.
    return result(res.ok ? 204 : 503);
  } catch {
    return result(503);
  }
}
