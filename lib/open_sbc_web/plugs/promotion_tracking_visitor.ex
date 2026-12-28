defmodule OpenSbcWeb.Plugs.PromotionTrackingVisitor do
  @moduledoc false

  import Plug.Conn

  @session_key "promotion_tracking_visitor"

  def init(options), do: options

  def call(conn, _options) do
    visitor =
      get_session(conn, @session_key) ||
        (:crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false))

    conn
    |> put_session(@session_key, visitor)
    |> assign(:tracking_visitor, visitor)
  end
end
