import { handle } from "./handler.mjs";

const settings = [
  "SUPABASE_URL", "SUPABASE_ANON_KEY", "SUPABASE_SERVICE_ROLE_KEY",
  "CUPID_PROVIDER_LABEL", "CUPID_CHAT_URL", "CUPID_MODEL", "CUPID_API_KEY",
  "CUPID_FREE_LIMIT", "CUPID_PLUS_LIMIT", "CUPID_BUDGET_CENTS", "CUPID_COST_CENTS",
];
const env = Object.fromEntries(settings.map(k => [k, Deno.env.get(k)]));
Deno.serve((request) => handle(request, env));
