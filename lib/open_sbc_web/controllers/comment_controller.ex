defmodule OpenSbcWeb.CommentController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Community.Application.Comments.{DeleteSandboxComment, PostSandboxComment}
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbcWeb.{ClientAddress, DirectoryComponents, SandboxController}

  def create(conn, %{"slug" => slug} = params) do
    comment_params = comment_params(params)

    attempt = %{
      body: Map.get(comment_params, "body"),
      human_token: human_token(params),
      remote_ip: ClientAddress.ip(conn)
    }

    case PostSandboxComment.call(conn.assigns.viewer, slug, attempt) do
      {:ok, sandbox} ->
        conn
        |> put_flash(:info, "Comment posted.")
        |> redirect(to: DirectoryComponents.comment_page_path(sandbox.slug, 1))

      {:error, {:invalid, errors}} ->
        show_again(conn, slug, comment_params, errors, nil, 422)

      {:error, :rate_limited} ->
        show_again(
          conn,
          slug,
          comment_params,
          [],
          "You have posted several comments in a short time. Wait a few minutes, then try again.",
          429
        )

      {:error, :human_check_failed} ->
        show_again(
          conn,
          slug,
          comment_params,
          [],
          "We could not confirm that you are a person. Complete the check, then post again.",
          422
        )

      {:error, :human_check_unavailable} ->
        show_again(
          conn,
          slug,
          comment_params,
          [],
          "The spam check is not responding. Wait a moment, then post again.",
          503
        )

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def delete(conn, %{"slug" => slug, "id" => id} = params) do
    page = page_number(params)

    case DeleteSandboxComment.call(conn.assigns.viewer, slug, id) do
      {:ok, sandbox} ->
        conn
        |> put_flash(:info, "Comment removed.")
        |> redirect(to: DirectoryComponents.comment_page_path(sandbox.slug, page))

      {:error, :comment_not_found} ->
        conn
        |> put_flash(:info, "That comment was already removed.")
        |> redirect(to: DirectoryComponents.comment_page_path(slug, page))

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp show_again(conn, slug, comment_params, errors, message, status) do
    case FetchSandboxSummary.call(slug, conn.assigns.viewer) do
      {:ok, sandbox} ->
        conn
        |> put_status(status)
        |> SandboxController.render_show(sandbox,
          comment_form: form_for(comment_params, "comment", errors),
          comment_error: message
        )

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp comment_params(%{"comment" => %{"body" => body}}) when is_binary(body),
    do: %{"body" => body}

  defp comment_params(_params), do: %{"body" => ""}

  defp human_token(%{"cf-turnstile-response" => token}) when is_binary(token), do: token
  defp human_token(_params), do: nil
end
