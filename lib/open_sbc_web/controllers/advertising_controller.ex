defmodule OpenSbcWeb.AdvertisingController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Advertising.Application.Promotions

  def index(conn, %{"slug" => slug}) do
    case Promotions.manage(slug, conn.assigns.viewer) do
      {:ok, view} ->
        conn
        |> put_page(page_title: "Promote your sandbox · #{view.sandbox.name}", section: :index)
        |> render(:index, view)

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)

      {:error, _reason} ->
        not_found(conn)
    end
  end

  def create(conn, %{"slug" => slug, "campaign" => %{"target" => target}}) do
    case parse_target(target) do
      {:ok, type, id} ->
        create_campaign(conn, slug, type, id)

      :error ->
        conn
        |> put_flash(:error, "Choose an eligible sandbox, job, or update.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")
    end
  end

  def create(conn, %{"slug" => slug}) do
    conn
    |> put_flash(:error, "Choose an item to promote.")
    |> redirect(to: ~p"/sandboxes/#{slug}/advertising")
  end

  def pause(conn, %{"slug" => slug, "id" => id}) do
    case Promotions.pause(slug, conn.assigns.viewer, id) do
      :ok ->
        conn
        |> put_flash(:info, "Promotion paused.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)

      {:error, _reason} ->
        not_found(conn)
    end
  end

  defp create_campaign(conn, slug, type, id) do
    case Promotions.create(slug, conn.assigns.viewer, type, id) do
      {:ok, _id} ->
        conn
        |> put_flash(:info, "Promotion saved.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")

      {:error, :not_available} ->
        conn
        |> put_flash(:error, "Promotion is not available in this release phase.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")

      {:error, :already_promoted} ->
        conn
        |> put_flash(:error, "That item already has a promotion.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)

      {:error, _reason} ->
        conn
        |> put_flash(:error, "Choose an eligible sandbox, job, or update.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")
    end
  end

  defp parse_target(value) when is_binary(value) do
    case String.split(value, ":", parts: 2) do
      [type, id] when type in ["sandbox", "job", "update"] -> {:ok, type, id}
      _other -> :error
    end
  end

  defp parse_target(_value), do: :error
end
