defmodule OpenSbcWeb.UpdateCommentController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Community.Application.{CommentOnUpdate, DeleteUpdateComment, ShowUpdate}
  alias OpenSbc.Protection.Application.VerifyHuman
  alias OpenSbcWeb.{ClientAddress, UpdateController}

  def create(conn, %{"id" => update_id} = params) do
    comment_params = nested_params(params, "comment")

    with :ok <- verify_human(conn, params),
         {:ok, posted} <- CommentOnUpdate.call(update_id, conn.assigns.viewer, comment_params) do
      path = ~p"/sandboxes/#{posted.sandbox_slug}/updates/#{posted.update_id}"

      conn
      |> put_flash(:info, "Comment posted.")
      |> redirect(to: path <> "#comment-#{posted.comment_id}")
    else
      {:error, {:invalid, errors}} ->
        rerender(conn, update_id, comment_params, errors, 422)

      {:error, {:human_check, message}} ->
        conn
        |> put_flash(:error, message)
        |> rerender(update_id, comment_params, [], 422)

      {:error, :rate_limited} ->
        conn
        |> put_flash(
          :error,
          "You have posted a lot of comments in the last hour. Wait a while and try again."
        )
        |> rerender(update_id, comment_params, [], 429)

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def delete(conn, %{"id" => update_id, "comment_id" => comment_id}) do
    case DeleteUpdateComment.call(update_id, comment_id, conn.assigns.viewer) do
      {:ok, deleted} ->
        path = ~p"/sandboxes/#{deleted.sandbox_slug}/updates/#{deleted.update_id}"

        conn
        |> put_flash(:info, "Comment deleted.")
        |> redirect(to: path <> "#comments")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp rerender(conn, update_id, comment_params, errors, status) do
    case ShowUpdate.call(update_id, conn.assigns.viewer) do
      {:ok, view} ->
        form = form_for(comment_params, "comment", errors)
        UpdateController.render_show(conn, view, form, status)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp verify_human(conn, params) do
    token =
      case params["cf-turnstile-response"] do
        value when is_binary(value) -> value
        _missing -> nil
      end

    case VerifyHuman.call(token, ClientAddress.ip(conn)) do
      :ok ->
        :ok

      {:error, :unavailable} ->
        {:error, {:human_check, "We could not confirm you are human. Try again in a moment."}}

      {:error, _failed} ->
        {:error, {:human_check, "Confirm you are human, then post your comment again."}}
    end
  end

  defp nested_params(params, key) do
    case params[key] do
      nested when is_map(nested) and not is_struct(nested) -> nested
      _missing -> %{}
    end
  end
end
