defmodule OpenSbcWeb.Plugs.MediaFiles do
  @moduledoc false

  @behaviour Plug

  @impl Plug
  def init(options), do: options

  @impl Plug
  def call(%Plug.Conn{path_info: ["media" | _rest]} = conn, _options) do
    Plug.Static.call(conn, static_options())
  end

  def call(conn, _options), do: conn

  defp static_options do
    case :persistent_term.get(__MODULE__, nil) do
      nil ->
        options =
          Plug.Static.init(
            at: "/media",
            from: Application.fetch_env!(:open_sbc, :media_path),
            gzip: false,
            headers: %{
              "cache-control" => "public, max-age=31536000, immutable",
              "x-content-type-options" => "nosniff",
              "content-security-policy" => "default-src 'none'; sandbox"
            }
          )

        :persistent_term.put(__MODULE__, options)
        options

      options ->
        options
    end
  end
end
