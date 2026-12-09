defmodule OpenSbcWeb.Admin.BannerController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.Site.Application.Admin.{
    ActivateBanner,
    CreateBanner,
    DeleteBanner,
    EditBanner,
    FetchBanner,
    ListBanners,
    TakeDownBanner
  }

  @new_banner %{
    "message" => "",
    "level" => "info",
    "link_url" => "",
    "link_label" => "",
    "publish" => true
  }

  def index(conn, %{"edit" => id}) do
    case FetchBanner.call(conn.assigns.viewer, id) do
      {:ok, banner} -> render_index(conn, banner, banner_values(banner), [])
      {:error, reason} -> refuse(conn, reason)
    end
  end

  def index(conn, _params), do: render_index(conn, nil, @new_banner, [])

  def create(conn, params) do
    form = form_params(params, "banner")

    case CreateBanner.call(conn.assigns.viewer, form) do
      {:ok, :shown} ->
        conn
        |> put_flash(:info, "Banner saved and shown on every page.")
        |> redirect(to: ~p"/admin/banners")

      {:ok, :saved} ->
        conn
        |> put_flash(:info, "Banner saved. Show it from the list when you are ready.")
        |> redirect(to: ~p"/admin/banners")

      {:error, {:invalid, errors}} ->
        conn
        |> put_status(422)
        |> render_index(nil, Map.merge(@new_banner, form), errors)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def update(conn, %{"id" => id} = params) do
    viewer = conn.assigns.viewer
    to = ~p"/admin/banners"

    case Map.get(params, "change") do
      "activate" ->
        finish(conn, ActivateBanner.call(viewer, id), to, "Banner shown on every page.")

      "deactivate" ->
        finish(conn, TakeDownBanner.call(viewer, id), to, "Banner taken down.")

      _save ->
        save(conn, id, form_params(params, "banner"))
    end
  end

  def delete(conn, %{"id" => id}) do
    finish(
      conn,
      DeleteBanner.call(conn.assigns.viewer, id),
      ~p"/admin/banners",
      "Banner deleted."
    )
  end

  defp save(conn, id, form) do
    case EditBanner.call(conn.assigns.viewer, id, form) do
      {:ok, _id} ->
        conn
        |> put_flash(:info, "Banner saved.")
        |> redirect(to: ~p"/admin/banners")

      {:error, {:invalid, errors}} ->
        case FetchBanner.call(conn.assigns.viewer, id) do
          {:ok, banner} ->
            conn
            |> put_status(422)
            |> render_index(banner, Map.merge(banner_values(banner), form), errors)

          {:error, reason} ->
            refuse(conn, reason)
        end

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp render_index(conn, editing, values, errors) do
    case ListBanners.call(conn.assigns.viewer) do
      {:ok, banners} ->
        conn
        |> put_page(page_title: "Banners")
        |> render(:index,
          banners: banners,
          live: Enum.find(banners, & &1.active),
          editing: editing,
          form: form_for(values, "banner", errors),
          errors: errors
        )

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp banner_values(banner) do
    %{
      "message" => banner.message,
      "level" => banner.level,
      "link_url" => banner.link_url || "",
      "link_label" => banner.link_label || ""
    }
  end
end
