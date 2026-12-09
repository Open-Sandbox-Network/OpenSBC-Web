defmodule OpenSbcWeb.ManageController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Directory.Application.Listings.{ShowManageOverview, ShowOwnerDashboard}
  alias OpenSbc.Directory.Domain.RecordId

  def index(conn, params) do
    render_overview(conn, claim_slug(params), form_for(%{}, "claim"))
  end

  def show(conn, %{"slug" => slug}) do
    case ShowOwnerDashboard.call(conn.assigns.viewer, slug) do
      {:ok, dashboard} ->
        conn
        |> put_page(page_title: "Manage #{dashboard.sandbox.name}")
        |> render(:show, dashboard: dashboard)

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        redirect_legacy_id(conn, slug)
    end
  end

  def render_overview(conn, claim_slug, claim_form, options \\ []) do
    {:ok, overview} = ShowManageOverview.call(conn.assigns.viewer, claim_slug)

    conn
    |> put_status(Keyword.get(options, :status, 200))
    |> put_view(html: OpenSbcWeb.ManageHTML)
    |> put_page(page_title: "Your sandboxes")
    |> render(:index,
      overview: overview,
      claim_form: claim_form,
      claim_notice: Keyword.get(options, :notice)
    )
  end

  defp claim_slug(%{"claim" => slug}) when is_binary(slug) and byte_size(slug) in 1..200, do: slug
  defp claim_slug(_params), do: nil

  defp redirect_legacy_id(conn, slug) do
    with {:ok, id} <- RecordId.parse(slug),
         {:ok, dashboard} <- ShowOwnerDashboard.call(conn.assigns.viewer, id) do
      conn
      |> put_status(:moved_permanently)
      |> redirect(to: ~p"/manage/#{dashboard.sandbox.slug}")
    else
      {:error, :forbidden} -> forbidden(conn)
      _not_found -> not_found(conn)
    end
  end
end
