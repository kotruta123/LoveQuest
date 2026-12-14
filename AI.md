# Optional Cupid providers

## Local experience

Open **Us → Ask Cupid** for the existing on-device templates and writing tools. Choose **Studio** to explore 17 preset topics. Every topic includes offline suggestions. Templates are always the initial choice.

On the web, **On this device** becomes available only when the browser reports an already installed LanguageModel through the Prompt API. The app does not start a model download. Model support depends on the browser, hardware, language and policy. The native mobile builds keep the templates. Neither mode sends prompts to HugShuffle. AI text is a draft that stays in the current screen. Review it before using it.

## Cloud setup for the app operator

No network AI request occurs in the default build. Hosted inference may incur costs. Leave the provider disabled until its terms, pricing, privacy, regional availability and data retention have been reviewed.

1. Apply the migrations in filename order to an isolated test project. The Cupid migration adds two private usage tables and one RPC available only to the service role.
2. In Supabase Edge Function secrets set the values below. Standard project values SUPABASE_URL, SUPABASE_ANON_KEY and SUPABASE_SERVICE_ROLE_KEY are supplied by Supabase. Never put private keys in Dart, Git, an app bundle or a public web directory.
3. Deploy the function at supabase/functions/cupid using `supabase functions deploy cupid`. Keep JWT verification enabled where supported by the project's signing configuration. The handler independently verifies each bearer token against the project's Auth endpoint and rejects anonymous accounts.
4. Follow AUTH.md for signed-in builds. Add `--dart-define=CUPID_PROVIDER_LABEL=ProviderName` to the Flutter build command, replacing ProviderName with the name in the server configuration. This is the only AI-specific value exposed to the app. Keep its spelling identical on the server so consent cannot silently transfer to a differently named provider.
5. Open **Connect online → Cloud Cupid** after sign-in. Choose Cloud AI, pick a preset and tone, then review and approve one request. Canceling leaves all choices on the device. Cloud access can still be declined by a plan limit, a cooling period or the global budget. Failed generations return to a clearly labeled template.

| Edge setting | Meaning |
| --- | --- |
| CUPID_PROVIDER_LABEL | Human-readable name shown when requesting consent |
| CUPID_CHAT_URL | Trusted HTTPS endpoint supporting chat completions with bearer authentication, messages and max_tokens. Do not include secrets or query strings |
| CUPID_MODEL | Model name available through the chosen endpoint |
| CUPID_API_KEY | Secret API key, stored only on the server |
| CUPID_FREE_LIMIT | Monthly calls per free account, defaults to zero |
| CUPID_PLUS_LIMIT | Monthly calls per Plus account, from the free limit up to 1,000 |
| CUPID_BUDGET_CENTS | Total monthly reservation ceiling in whole cents, up to 1,000,000 |
| CUPID_COST_CENTS | Positive, conservative upper bound on the price of a single request in whole cents |

The app sends only the selected intent and tone, the displayed provider label and consent flag to its backend along with normal account authentication. The worker substitutes fixed instructions for the two categories. It sends no names, chat or journal entries, device identifiers, contact details, or account tokens to the AI endpoint. Do not enable request-body logging. Hosting and inference services can maintain their own operational logs. Publish provider-specific disclosures before enabling the service.

## Limits and verification

The worker reserves the configured cost before requesting at most 150 output tokens. The global lock serializes reservations. Each account can submit once per 30 seconds and shares Plus eligibility through the current partner. Usage counts are individual, measured by UTC month. A failed provider call still consumes its reservation. Configure the maximum cost to include all input and output tokens, minimum fees and provider-specific charges. This estimate cannot control the provider's billing. Set a separate hard limit with the provider and review it on price changes. A missing budget or zero budget stops new calls.

The private usage table stores the account ID, UTC month, count and last request time. Account deletion cascades to the usage rows. The separate project totals stay anonymous. Set a retention period and purge obsolete records under the operator's policy. No generated text is stored on this server.

- `flutter test test/cupid_test.dart test/cloud_cupid_test.dart` checks local templates and default mode.
- `node --test supabase/tests/cupid_edge.test.mjs` tests the worker using simulated authentication, quota and inference responses.
- Run `supabase/tests/cupid.sql` in a disposable PostgreSQL test database following DATABASE.md to check permissions, quotas, cooldown, reservations and deletion.
- Before release, verify authorization, consent cancellation, disabled budgets, account switching, refunds, timeouts and error messages against a dedicated staging backend. Test the browser model on supported hardware. Model behavior and provider billing require separate review.
