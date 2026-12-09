defmodule OpenSbcWeb.ClaimController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Directory.Application.Listings.SubmitClaim
  alias OpenSbcWeb.ManageController

  def create(conn, %{"slug" => slug} = params) do
    claim_params =
      case params["claim"] do
        %{} = claim -> claim
        _missing -> %{}
      end

    case SubmitClaim.call(conn.assigns.viewer, slug, claim_params) do
      {:ok, _claim} ->
        conn
        |> put_flash(:info, "Claim sent. Its status appears under Your claims.")
        |> redirect(to: ~p"/manage")

      {:error, {:invalid, errors}} ->
        ManageController.render_overview(conn, slug, form_for(claim_params, "claim", errors),
          status: 422
        )

      {:error, :rate_limited} ->
        ManageController.render_overview(conn, slug, form_for(claim_params, "claim"),
          status: 429,
          notice: "Too many attempts. Wait a few minutes and try again."
        )

      {:error, {:blocked, _block}} ->
        redirect(conn, to: ~p"/manage?claim=#{slug}")

      {:error, :not_found} ->
        not_found(conn)

      {:error, :forbidden} ->
        forbidden(conn)
    end
  end
end
