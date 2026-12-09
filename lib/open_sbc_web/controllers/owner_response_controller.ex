defmodule OpenSbcWeb.OwnerResponseController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Reviews.Application.{
    FetchReviewForResponse,
    RemoveReviewResponse,
    RespondToReview
  }

  def save(conn, %{"id" => id} = params) do
    text = response_text(params)

    case RespondToReview.call(id, conn.assigns.viewer, text) do
      {:ok, target} ->
        conn
        |> put_flash(:info, "Response saved.")
        |> redirect(to: back_path(params, target))

      {:error, {:invalid, errors}} ->
        render_with_errors(conn, id, params, text, errors)

      {:error, :rate_limited} ->
        render_with_errors(conn, id, params, text,
          body: "You have saved many responses in the last hour. Try again later."
        )

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def delete(conn, %{"id" => id} = params) do
    case RemoveReviewResponse.call(id, conn.assigns.viewer) do
      {:ok, target} ->
        conn
        |> put_flash(:info, "Response deleted.")
        |> redirect(to: back_path(params, target))

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp render_with_errors(conn, id, params, text, errors) do
    case FetchReviewForResponse.call(id, conn.assigns.viewer) do
      {:ok, %{review: review, sandbox: sandbox}} ->
        return_to =
          local_path(
            params["return_to"],
            ~p"/sandboxes/#{sandbox.slug}/reviews" <> "#review-#{review.id}"
          )

        conn
        |> put_status(422)
        |> put_page(page_title: "Respond to a review of #{sandbox.name}", section: :index)
        |> render(:edit,
          sandbox: sandbox,
          review: review,
          form: form_for(%{"body" => text}, "response", errors),
          return_to: return_to
        )

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp response_text(params) do
    case params["response"] do
      %{"body" => body} when is_binary(body) -> body
      _other -> ""
    end
  end

  defp back_path(params, %{sandbox_slug: slug, review_id: review_id}) do
    local_path(params["return_to"], ~p"/sandboxes/#{slug}/reviews" <> "#review-#{review_id}")
  end
end
