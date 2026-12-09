import Config

config :open_sbc, OpenSbcWeb.Endpoint, cache_static_manifest: "priv/static/cache_manifest.json"

config :open_sbc, OpenSbcWeb.Endpoint,
  force_ssl: [
    rewrite_on: [:x_forwarded_proto],
    hsts: true,
    exclude: [paths: ["/health"], hosts: ["localhost", "127.0.0.1"]]
  ]

config :swoosh, api_client: Swoosh.ApiClient.Req
config :swoosh, local: false

config :logger, level: :info
