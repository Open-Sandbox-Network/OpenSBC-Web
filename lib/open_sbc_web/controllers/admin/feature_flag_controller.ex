defmodule OpenSbcWeb.Admin.FeatureFlagController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.FeatureFlags.Application.ManageFeatureFlags

  def index(conn, _params) do
    case ManageFeatureFlags.list(conn.assigns.viewer) do
      {:ok, flags} ->
        flags =
          Enum.map(flags, fn flag ->
            Map.put(
              flag,
              :state,
              OpenSbc.FeatureFlags.Domain.FeatureFlag.evaluate(flag, DateTime.utc_now()).state
            )
          end)

        conn
        |> put_page(page_title: "Feature flags")
        |> render(:index, flags: flags)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def create(conn, %{"flag" => params}) when is_map(params) and not is_struct(params) do
    case ManageFeatureFlags.create(conn.assigns.viewer, params) do
      :ok ->
        conn
        |> put_flash(:info, "Feature flag created.")
        |> redirect(to: ~p"/admin/feature-flags")

      {:error, {:invalid, errors}} ->
        conn
        |> put_flash(:error, OpenSbcWeb.Admin.ControllerSupport.first_message(errors))
        |> redirect(to: ~p"/admin/feature-flags")

      {:error, :exists} ->
        conn
        |> put_flash(:error, "That feature key already exists.")
        |> redirect(to: ~p"/admin/feature-flags")

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def create(conn, _params), do: invalid_form(conn)

  def update(conn, %{"id" => key, "flag" => params})
      when is_map(params) and not is_struct(params) do
    case ManageFeatureFlags.update(conn.assigns.viewer, key, params) do
      :ok ->
        conn
        |> put_flash(:info, "Feature schedule saved.")
        |> redirect(to: ~p"/admin/feature-flags")

      {:error, {:invalid, errors}} ->
        conn
        |> put_flash(:error, OpenSbcWeb.Admin.ControllerSupport.first_message(errors))
        |> redirect(to: ~p"/admin/feature-flags")

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def update(conn, _params), do: invalid_form(conn)

  defp invalid_form(conn) do
    conn
    |> put_flash(:error, "Enter valid feature settings.")
    |> redirect(to: ~p"/admin/feature-flags")
  end
end
