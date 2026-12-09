defmodule OpenSbcWeb.SuggestionVoteController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Community.Application.{VoteForSuggestion, WithdrawSuggestionVote}

  def create(conn, %{"id" => id} = params) do
    respond(conn, params, VoteForSuggestion.call(id, conn.assigns.viewer))
  end

  def delete(conn, %{"id" => id} = params) do
    respond(conn, params, WithdrawSuggestionVote.call(id, conn.assigns.viewer))
  end

  defp respond(conn, params, {:ok, voted}) do
    fallback = ~p"/sandboxes/#{voted.sandbox_slug}/suggestions"
    redirect(conn, to: local_path(params["return_to"], fallback))
  end

  defp respond(conn, params, {:error, :voting_closed}) do
    conn
    |> put_flash(:error, "Voting has closed on this suggestion.")
    |> redirect(to: local_path(params["return_to"]))
  end

  defp respond(conn, params, {:error, :rate_limited}) do
    conn
    |> put_flash(:error, "You are voting very quickly. Wait a few minutes and try again.")
    |> redirect(to: local_path(params["return_to"]))
  end

  defp respond(conn, _params, {:error, :forbidden}), do: forbidden(conn)
  defp respond(conn, _params, {:error, :not_found}), do: not_found(conn)
end
