import Config

config :open_sbc,
  ecto_repos: [OpenSbc.Repo],
  generators: [timestamp_type: :utc_datetime]

config :open_sbc, OpenSbcWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: OpenSbcWeb.ErrorHTML, json: OpenSbcWeb.ErrorJSON],
    root_layout: {OpenSbcWeb.Layouts, :root},
    layout: {OpenSbcWeb.Layouts, :app}
  ],
  pubsub_server: OpenSbc.PubSub,
  live_view: [signing_salt: "GRKpvNOa"]

config :open_sbc, OpenSbc.Mailer, adapter: Swoosh.Adapters.Local

config :esbuild,
  version: "0.25.4",
  open_sbc: [
    args:
      ~w(js/live.ts js/passkeys.ts css/app.css --bundle --target=es2022 --outdir=../priv/static/assets --external:/fonts/* --external:/images/*),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

import_config "#{config_env()}.exs"
