# OpenSBC Web
The one and only index.

## Run it locally

You'll need:
- Elixir 1.20 
- BunJS
- ffmpeg

If you are on Windows, you will also need to install VS C++ Build tools for Argon2.

### Quick Start;
```sh
mix setup
mix phx.server
```

Main: http://localhost:4000 
Emails: http://localhost:4000/dev/mailbox

## Checks

```sh
mix format --check-formatted
mix compile --warnings-as-errors
mix architecture.check
mix assets.check
mix test
```

## Production

Build the `Dockerfile` and set these variables:

| Variable | Purpose |
|---|---|
| `SECRET_KEY_BASE` | At least 64 bytes, from `mix phx.gen.secret` |
| `PHX_HOST` | Public host name, for example `open-sbc.org` |
| `DATABASE_PATH` | SQLite file on a persistent volume, for example `/data/open_sbc.db` |
| `MEDIA_PATH` | Image folder on the same volume, for example `/data/media` |
| `TURNSTILE_SITE_KEY`, `TURNSTILE_SECRET_KEY` | Cloudflare Turnstile |
| `RESEND_API_KEY`, `MAIL_FROM` | Outgoing email |
| `RECORDS_SIGNING_KEY` | Base64 32-byte Ed25519 seed that signs Records entries |
| `DISCORD_CLIENT_ID`, `DISCORD_CLIENT_SECRET` | Optional, for Discord linking |
| `STRIPE_SECRET_KEY` | Optional Stripe secret key for advertising credit Checkout |
| `STRIPE_WEBHOOK_SECRET` | Optional endpoint signing secret for `/stripe/webhook` |

Migrations run on start. The health check is `/health`.

Advertising billing is disabled by default. Configure both Stripe values, add a webhook for
`checkout.session.completed` at `/stripe/webhook`, then enable the `advertising_billing` feature
flag in the admin panel. Credits cost $0.10 per verified click or $1.00 per 1,000 verified views.
Each advertiser receives a one-time $50 ad credit after $50 of actual promotion usage. Credit
top-ups are $5-$500 and are non-withdrawable.
