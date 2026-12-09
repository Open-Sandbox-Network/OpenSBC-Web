defmodule OpenSbcWeb.UpdateReactionController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Community.Application.ToggleUpdateReaction

  def toggle(conn, %{"id" => update_id} = params) do
    case ToggleUpdateReaction.call(update_id, conn.assigns.viewer, params["reaction"]) do
      {:ok, toggled} ->
        fallback = ~p"/sandboxes/#{toggled.sandbox_slug}/updates/#{toggled.update_id}"
        redirect(conn, to: local_path(params["return_to"], fallback))

      {:error, {:invalid, _errors}} ->
        conn
        |> put_flash(:error, "Choose one of the listed reactions.")
        |> redirect(to: local_path(params["return_to"]))

      {:error, :rate_limited} ->
        conn
        |> put_flash(:error, "You are reacting very quickly. Wait a few minutes and try again.")
        |> redirect(to: local_path(params["return_to"]))

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end
end
