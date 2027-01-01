defmodule OpenSbcWeb.PromotionTrackingController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Advertising.Application.Promotions
  alias OpenSbc.Community.Domain.RecordId
  alias OpenSbcWeb.ClientAddress

  @pixel <<71, 73, 70, 56, 57, 97, 1, 0, 1, 0, 128, 0, 0, 0, 0, 0, 255, 255, 255, 33, 249, 4, 1,
           0, 0, 0, 0, 44, 0, 0, 0, 0, 1, 0, 1, 0, 0, 2, 2, 68, 1, 0, 59>>

  def view(conn, %{"id" => value}) do
    with {:ok, campaign_id} <- RecordId.parse(value) do
      if OpenSbcWeb.PromotionTracking.valid?(
           campaign_id,
           "view",
           conn.params["token"],
           tracking_visitor(conn)
         ) do
        case Promotions.record_view(
               campaign_id,
               visitor_hash(conn, campaign_id),
               Date.utc_today(),
               viewer_id(conn)
             ) do
          {:error, :not_found} -> not_found(conn)
          {:error, _reason} -> send_resp(conn, :service_unavailable, "")
          _result -> pixel(conn)
        end
      else
        pixel(conn)
      end
    else
      _error -> not_found(conn)
    end
  end

  def view(conn, _params), do: not_found(conn)

  def click(conn, %{"id" => value}) do
    with {:ok, campaign_id} <- RecordId.parse(value),
         {:ok, path} <- Promotions.destination(campaign_id) do
      if OpenSbcWeb.PromotionTracking.valid?(
           campaign_id,
           "click",
           conn.params["token"],
           tracking_visitor(conn)
         ) and
           click_navigation?(conn) do
        case Promotions.record_click(
               campaign_id,
               visitor_hash(conn, campaign_id),
               Date.utc_today(),
               viewer_id(conn)
             ) do
          {:error, reason}
          when reason not in [:insufficient_balance, :not_found, :not_available] ->
            send_resp(conn, :service_unavailable, "")

          _result ->
            redirect(conn, to: path)
        end
      else
        redirect(conn, to: path)
      end
    else
      _error -> not_found(conn)
    end
  end

  def click(conn, _params), do: not_found(conn)

  defp pixel(conn) do
    conn
    |> put_resp_content_type("image/gif")
    |> put_resp_header("cache-control", "no-store")
    |> send_resp(:ok, @pixel)
  end

  defp visitor_hash(conn, campaign_id) do
    key =
      Application.fetch_env!(:open_sbc, :records_signing_key)
      |> Base.decode64!()

    ip = ClientAddress.ip(conn)
    day = Date.utc_today() |> Date.to_iso8601()

    :crypto.mac(
      :hmac,
      :sha256,
      key,
      day <> "|" <> Integer.to_string(campaign_id) <> "|" <> ip
    )
    |> Base.encode16(case: :lower)
  end

  defp click_navigation?(conn) do
    with ["navigate"] <- get_req_header(conn, "sec-fetch-mode"),
         ["document"] <- get_req_header(conn, "sec-fetch-dest"),
         [site] when site in ["same-origin", "none"] <- get_req_header(conn, "sec-fetch-site") do
      true
    else
      _headers -> false
    end
  end

  defp tracking_visitor(conn), do: get_session(conn, "promotion_tracking_visitor")

  defp viewer_id(%{assigns: %{viewer: %{id: id}}}), do: id
  defp viewer_id(_conn), do: nil
end
