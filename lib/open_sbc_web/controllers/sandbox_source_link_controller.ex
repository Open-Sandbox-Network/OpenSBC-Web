defmodule OpenSbcWeb.SandboxSourceLinkController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Directory.Application.{AddSourceLink, FetchSandboxSummary, RemoveSourceLink}
  alias OpenSbcWeb.SandboxController

  def create(conn, %{"slug" => slug} = params) do
    link_params = link_params(params)

    attempt = %{url: Map.get(link_params, "url"), label: Map.get(link_params, "label")}

    case AddSourceLink.call(conn.assigns.viewer, slug, attempt) do
      {:ok, sandbox} ->
        conn
        |> put_flash(:info, "Link added.")
        |> redirect(to: source_path(sandbox.slug))

      {:error, {:invalid, errors}} ->
        show_again(conn, slug, link_params, errors)

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def delete(conn, %{"slug" => slug, "id" => id}) do
    case RemoveSourceLink.call(conn.assigns.viewer, slug, id) do
      {:ok, sandbox} ->
        conn
        |> put_flash(:info, "Link removed.")
        |> redirect(to: source_path(sandbox.slug))

      {:error, :link_not_found} ->
        conn
        |> put_flash(:info, "That link was already removed.")
        |> redirect(to: source_path(slug))

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp show_again(conn, slug, link_params, errors) do
    case FetchSandboxSummary.call(slug, conn.assigns.viewer) do
      {:ok, sandbox} ->
        conn
        |> put_status(422)
        |> SandboxController.render_show(sandbox,
          source_link_form: form_for(link_params, "source_link", errors)
        )

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp source_path(slug), do: ~p"/sandboxes/#{slug}" <> "#source"

  defp link_params(%{"source_link" => %{} = fields}) do
    %{"url" => text_field(fields, "url"), "label" => text_field(fields, "label")}
  end

  defp link_params(_params), do: %{"url" => "", "label" => ""}

  defp text_field(fields, key) do
    case Map.get(fields, key) do
      value when is_binary(value) -> value
      _other -> ""
    end
  end
end
