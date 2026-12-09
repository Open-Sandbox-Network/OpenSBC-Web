defmodule OpenSbcWeb.EmbedController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Reviews.Application.ShowReviewEmbed
  alias OpenSbc.Reviews.Domain.ReviewEmbed

  @content_security_policy "default-src 'none'; style-src 'unsafe-inline'; img-src 'self' data:; frame-ancestors *"

  def reviews(conn, %{"sandbox_id" => sandbox_id} = params) do
    case ShowReviewEmbed.call(sandbox_id, params) do
      {:ok, %{embed: embed, palette: palette}} ->
        conn
        |> put_embed_headers("public, max-age=300")
        |> render(:reviews, layout: false, embed: embed, palette: palette)

      {:error, :not_found} ->
        conn
        |> put_embed_headers("public, max-age=60")
        |> put_status(:not_found)
        |> render(:not_found, layout: false, palette: ReviewEmbed.palette(params["theme"]))
    end
  end

  defp put_embed_headers(conn, cache_control) do
    conn
    |> delete_resp_header("x-frame-options")
    |> put_resp_header("content-security-policy", @content_security_policy)
    |> put_resp_header("cache-control", cache_control)
    |> put_resp_header("cross-origin-resource-policy", "cross-origin")
    |> put_resp_header("x-content-type-options", "nosniff")
    |> put_resp_header("referrer-policy", "strict-origin-when-cross-origin")
    |> put_resp_header("x-robots-tag", "noindex")
  end
end
