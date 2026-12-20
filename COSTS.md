# Cost boundaries

The public 0.6 test uses the existing site, a small room database and one Supabase Free project in Frankfurt. No paid plan was enabled. Keep live sharing and street map requests optional. Recheck capacity, email provider terms, [OpenFreeMap](https://openfreemap.org/) availability and service limits before inviting a larger group. The bundled world map works independently of the tile service.

For development without paid services, run the guest build locally with the defaults in [.env.example](.env.example). Shared-device games, the local scrapbook, reminders and Cupid templates require no paid API. A compatible browser can use an already installed model. Public hosting, bandwidth, hardware and distribution are separate expenses.

See the [service comparison and pricing snapshot](RESEARCH.md#online-services-and-cost-decisions). A guest Pocket date can use a public card code on a call. Players handle communication independently. The one-screen games and guest card codes need no backend. [Online rooms](LIVE.md) use a Worker and D1 storage. Two active devices polling every three seconds generate about 400 requests in ten minutes before moves, reactions and retries. Check actual hosting quotas and database usage before scaling the public test.

## Before enabling online services

| Service | What to budget for |
| --- | --- |
| [Supabase and email](AUTH.md) | Auth users, outbound mail, database compute and storage, backups, requests and egress. One active pairing or invitation screen polling every 15 seconds can make about 240 status calls per hour. A distance screen polling every eight seconds can make about 450 refreshes per hour, before user actions. |
| [Notifications](NOTIFICATIONS.md) | Worker invocations, scheduler, database jobs and network usage. A five-minute schedule runs 288 times per day even without pending messages. |
| [Cloud Cupid](AI.md) | Keep cloud inference disabled until pricing is reviewed. Set account quotas, a conservative per-request reservation, a monthly budget and a separate provider limit. Failed calls can consume reservations. The app's estimate cannot enforce a provider bill. |
| [Plus and packs](MONETIZATION.md) | Store memberships, commissions, tax, refunds and RevenueCat plan limits. The proposed US prices of $5.99 monthly or $39.99 annually cover a paired couple. Use store-localized prices. Gross prices are not net earnings. |

Use a separate test project. Check current regional pricing and free quotas, configure alerts and hard limits where available, and review usage before scaling. Budget for developer accounts, signing, device tests, support, privacy review and a domain if needed. Keep checkout disabled until sandbox and merchant checks pass. Neither free hosting at scale nor revenue is guaranteed.
