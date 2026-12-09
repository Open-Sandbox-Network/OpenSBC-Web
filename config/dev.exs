import Config

config :open_sbc, OpenSbc.Repo,
  database: Path.expand("../.agents/data/open_sbc_dev.db", __DIR__),
  pool_size: 5,
  stacktrace: true,
  show_sensitive_data_on_connection_error: true

config :open_sbc, :media_path, Path.expand("../.agents/data/media", __DIR__)

config :open_sbc, OpenSbcWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "7reTr9zMbwHe7baGrxQThlXjM0BLjg7QdreCbDrOjvv0phqAFdvo85kHw37jmTX3",
  watchers: [
    esbuild: {Esbuild, :install_and_run, [:open_sbc, ~w(--sourcemap=inline --watch)]}
  ]

config :open_sbc, dev_routes: true

config :logger, :default_formatter, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20
config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  debug_heex_annotations: true,
  debug_attributes: true,
  enable_expensive_runtime_checks: true

config :swoosh, :api_client, false
