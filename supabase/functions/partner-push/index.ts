import { dispatch } from "./worker.mjs";

const names = ["SUPABASE_URL", "SUPABASE_SERVICE_ROLE_KEY", "PUSH_CRON_SECRET",
               "FCM_PROJECT_ID", "FCM_CLIENT_EMAIL", "FCM_PRIVATE_KEY"];
const env = Object.fromEntries(names.map((k) => [k, Deno.env.get(k)]));
Deno.serve((request) => dispatch(request, env));
