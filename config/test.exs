import Config

config :open_sbc, OpenSbc.Repo,
  database: Path.expand("../.agents/data/open_sbc_test.db", __DIR__),
  pool_size: 5,
  pool: Ecto.Adapters.SQL.Sandbox

config :open_sbc, :media_path, Path.expand("../.agents/data/media_test", __DIR__)

config :open_sbc, :scheduled_work, false

config :open_sbc, OpenSbcWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "UXAq3l1DkiRIHkGhDtl0tDUXxAIXHETnu5QCCW6jinB1fPgZUzeUCvLGLoEzwV5+",
  server: false

config :open_sbc, OpenSbc.Mailer, adapter: Swoosh.Adapters.Test

config :swoosh, :api_client, false

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view, enable_expensive_runtime_checks: true

config :phoenix, sort_verified_routes_query_params: true
