defmodule OpenSbcWeb.ManageController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Directory.Application.Listings.{ShowManageOverview, ShowOwnerDashboard}
  alias OpenSbc.Directory.Domain.{RecordId, SandboxSummary}
  alias OpenSbc.Records.Application.ListOpenTransfers
  alias OpenSbc.Monitoring.Application.{AcknowledgeOutage, FetchSiteStatus, SetDowntimeAlerts}

  def index(conn, params) do
    render_overview(conn, claim_slug(params), form_for(%{}, "claim"))
  end

  def show(conn, %{"slug" => slug}) do
    case ShowOwnerDashboard.call(conn.assigns.viewer, slug) do
      {:ok, dashboard} ->
        conn
        |> put_page(page_title: "Manage #{dashboard.sandbox.name}")
        |> render(:show,
          dashboard: dashboard,
          site_status: site_status(dashboard.sandbox),
          viewer_is_owner:
            SandboxSummary.active_owner_id(dashboard.sandbox) == conn.assigns.viewer.id,
          open_transfer: ListOpenTransfers.for_sandbox(dashboard.sandbox.id, DateTime.utc_now()),
          transfer_form: form_for(%{}, "transfer")
        )

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        redirect_legacy_id(conn, slug)
    end
  end

  def update_monitoring(conn, %{"slug" => slug} = params) do
    enabled = params["alerts"] == "on"

    case SetDowntimeAlerts.call(conn.assigns.viewer, slug, enabled) do
      {:ok, slug} ->
        conn
        |> put_flash(:info, alerts_notice(enabled))
        |> redirect(to: ~p"/manage/#{slug}")

      {:error, :no_website} ->
        conn
        |> put_flash(:error, "Add a website to your listing before turning on downtime emails.")
        |> redirect(to: ~p"/manage/#{slug}")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def acknowledge_outage(conn, %{"slug" => slug}) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    case AcknowledgeOutage.call(conn.assigns.viewer, slug, now) do
      {:ok, slug} ->
        conn
        |> put_flash(:info, "Outage acknowledged. We will not email you again until it recovers.")
        |> redirect(to: ~p"/manage/#{slug}")

      {:error, :not_down} ->
        conn
        |> put_flash(:info, "Your website is no longer down.")
        |> redirect(to: ~p"/manage/#{slug}")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp alerts_notice(true), do: "We will email you when your website goes down."
  defp alerts_notice(false), do: "Downtime emails are off."

  defp site_status(%{shut_down_on: %Date{}}), do: nil

  defp site_status(%{website_url: url} = sandbox) when is_binary(url) and url != "",
    do: FetchSiteStatus.call(sandbox.id, Date.utc_today())

  defp site_status(_sandbox), do: nil

  def render_overview(conn, claim_slug, claim_form, options \\ []) do
    {:ok, overview} = ShowManageOverview.call(conn.assigns.viewer, claim_slug)

    conn
    |> put_status(Keyword.get(options, :status, 200))
    |> put_view(html: OpenSbcWeb.ManageHTML)
    |> put_page(page_title: "Your sandboxes")
    |> render(:index,
      overview: overview,
      incoming_transfers: ListOpenTransfers.incoming(conn.assigns.viewer, DateTime.utc_now()),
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
