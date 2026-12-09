defmodule OpenSbcWeb.Admin.RecordSuggestionController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.Records.Application.Admin.{
    ApproveEventSuggestion,
    DeclineEventSuggestion,
    ListEventSuggestions
  }

  def index(conn, _params) do
    case ListEventSuggestions.call(conn.assigns.viewer) do
      {:ok, suggestions} ->
        conn
        |> put_page(page_title: "Record suggestions")
        |> render(:index, suggestions: suggestions)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def approve(conn, %{"id" => id}) do
    case ApproveEventSuggestion.call(conn.assigns.viewer, id, DateTime.utc_now()) do
      {:ok, token} -> redirect(conn, to: ~p"/records/sign/#{token}")
      {:error, reason} -> refuse(conn, reason)
    end
  end

  def decline(conn, %{"id" => id}) do
    case DeclineEventSuggestion.call(conn.assigns.viewer, id, DateTime.utc_now()) do
      :ok ->
        conn
        |> put_flash(:info, "Suggestion declined.")
        |> redirect(to: ~p"/admin/record-suggestions")

      {:error, reason} ->
        refuse(conn, reason)
    end
  end
end
