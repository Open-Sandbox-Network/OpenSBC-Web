defmodule OpenSbcWeb.RecordSuggestionController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Records.Application.SuggestEvent

  def create(conn, %{"slug" => slug} = params) do
    suggestion = Map.get(params, "suggestion", %{})

    case SuggestEvent.call(conn.assigns.viewer, slug, suggestion, DateTime.utc_now()) do
      {:ok, slug} ->
        conn
        |> put_flash(:info, "Thanks. Staff will review your suggestion before it is added.")
        |> redirect(to: ~p"/records?#{[sandbox: slug]}")

      {:error, {:invalid, errors}} ->
        conn
        |> put_flash(:error, errors |> List.first() |> elem(1))
        |> redirect(to: ~p"/records?#{[sandbox: slug]}")

      {:error, :too_many} ->
        conn
        |> put_flash(:error, "You already have five suggestions waiting for this sandbox.")
        |> redirect(to: ~p"/records?#{[sandbox: slug]}")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end
end
