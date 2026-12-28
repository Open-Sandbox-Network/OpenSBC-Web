defmodule OpenSbcWeb.StripeWebhookController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Advertising.Application.StripeCheckout

  def create(conn, _params) do
    payload = conn.private[:stripe_raw_body]

    with true <- is_binary(payload) and byte_size(payload) <= 1_000_000,
         [signature] <- Plug.Conn.get_req_header(conn, "stripe-signature"),
         :ok <- StripeCheckout.handle_webhook(payload, signature) do
      send_resp(conn, :ok, "")
    else
      false ->
        send_resp(conn, :payload_too_large, "")

      _error ->
        send_resp(conn, :bad_request, "")
    end
  end
end
