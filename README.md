# OpenSBC Web

The website at open-sbc.org: the home of OpenSBC and the Index, a directory of
sandbox communities with reviews, technologies, jobs and a leaderboard.

Built with Phoenix 1.8, SQLite and plain CSS. Assets are bundled with esbuild;
Bun installs the asset tooling.

## Run it locally

Needs Elixir 1.20 (OTP 29), Bun and ffmpeg. On Windows, Argon2 also needs the
Visual Studio C++ build tools.

```sh
mix setup
mix phx.server
```

Open http://localhost:4000. Emails show at http://localhost:4000/dev/mailbox.

To load data from an export of the old Index database into an empty database:

```sh
mix open_sbc.import_legacy path/to/export.ndjson
```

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

Migrations run on start. The health check is `/health`.
