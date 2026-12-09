defmodule OpenSbcWeb.ReviewVoteController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Reviews.Application.SetHelpfulVote

  def create(conn, %{"id" => id} = params), do: vote(conn, id, params, :add)

  def delete(conn, %{"id" => id} = params), do: vote(conn, id, params, :remove)

  defp vote(conn, id, params, choice) do
    case SetHelpfulVote.call(id, conn.assigns.viewer, choice) do
      {:ok, target} ->
        conn
        |> put_flash(:info, confirmation(choice))
        |> redirect(to: back_path(params, target))

      {:error, :rate_limited} ->
        conn
        |> put_flash(
          :error,
          "You have voted on many reviews in a short time. Try again in a few minutes."
        )
        |> redirect(to: local_path(params["return_to"], "/"))

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp confirmation(:add), do: "Marked as helpful."
  defp confirmation(:remove), do: "Helpful vote removed."

  defp back_path(params, %{sandbox_slug: slug, review_id: review_id}) do
    local_path(params["return_to"], ~p"/sandboxes/#{slug}/reviews" <> "#review-#{review_id}")
  end
end
