import { handle } from "./handler.mjs";

const keys = [
  "SUPABASE_URL", "SUPABASE_SERVICE_ROLE_KEY", "RC_ENVIRONMENT",
  "RC_APPLE_APP_ID", "RC_GOOGLE_APP_ID", "RC_WEBHOOK_SECRET",
];
const env = Object.fromEntries(keys.map(key => [key, Deno.env.get(key)]));
Deno.serve(req => handle(req, env));
