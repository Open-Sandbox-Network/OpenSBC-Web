defmodule OpenSbcWeb.RecordDraftController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Directory.Application.Listings.ShowOwnerDashboard
  alias OpenSbc.Records.Application.DraftEntry

  def new(conn, %{"slug" => slug}) do
    render_form(conn, slug, form_for(%{"kind" => "statement"}, "record"))
  end

  def create(conn, %{"slug" => slug} = params) do
    record_params = Map.get(params, "record", %{})
    now = DateTime.utc_now()

    case DraftEntry.call(conn.assigns.viewer, slug, record_params, now) do
      {:ok, token} ->
        redirect(conn, to: ~p"/records/sign/#{token}")

      {:error, {:invalid, errors}} ->
        conn
        |> put_status(:unprocessable_entity)
        |> render_form(slug, form_for(record_params, "record", errors))

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp render_form(conn, slug, form) do
    case ShowOwnerDashboard.call(conn.assigns.viewer, slug) do
      {:ok, dashboard} ->
        conn
        |> put_page(page_title: "New record · #{dashboard.sandbox.name}")
        |> render(:new,
          sandbox: dashboard.sandbox,
          form: form,
          last_sequence: DraftEntry.last_sequence(dashboard.sandbox.id)
        )

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end
end
