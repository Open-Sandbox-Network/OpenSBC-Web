defmodule OpenSbcWeb.Endpoint do
  use Phoenix.Endpoint, otp_app: :open_sbc

  @session_options [
    store: :cookie,
    key: "_open_sbc",
    signing_salt: "nWhMQjqK",
    same_site: "Lax",
    secure: Mix.env() == :prod,
    max_age: 60 * 60 * 24 * 60
  ]

  def session_options, do: @session_options

  socket "/live", Phoenix.LiveView.Socket,
    websocket: [connect_info: [session: @session_options]],
    longpoll: [connect_info: [session: @session_options]]

  plug Plug.Static,
    at: "/",
    from: :open_sbc,
    gzip: not code_reloading?,
    only: OpenSbcWeb.static_paths(),
    raise_on_missing_only: code_reloading?

  plug OpenSbcWeb.Plugs.MediaFiles

  if code_reloading? do
    socket "/phoenix/live_reload/socket", Phoenix.LiveReloader.Socket
    plug Phoenix.LiveReloader
    plug Phoenix.CodeReloader
    plug Phoenix.Ecto.CheckRepoStatus, otp_app: :open_sbc
  end

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    json_decoder: Jason,
    body_reader: {OpenSbcWeb.Plugs.StripeRawBodyReader, :read_body, []},
    pass: ["text/html", "application/x-www-form-urlencoded", "multipart/form-data"],
    length: 12_000_000

  plug Plug.MethodOverride
  plug Plug.Head
  plug Plug.Session, @session_options
  plug OpenSbcWeb.Router
end
