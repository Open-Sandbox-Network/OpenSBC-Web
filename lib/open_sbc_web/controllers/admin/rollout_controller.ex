defmodule OpenSbcWeb.Admin.RolloutController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.Community.Application.ManageRolloutNotice

  def index(conn, _params) do
    case ManageRolloutNotice.get(conn.assigns.viewer) do
      {:ok, notice} ->
        conn |> put_page(page_title: "Job feature guidance") |> render(:index, notice: notice)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def update(conn, params) do
    case ManageRolloutNotice.update(conn.assigns.viewer, form_params(params, "notice")) do
      :ok ->
        conn |> put_flash(:info, "Guidance schedule saved.") |> redirect(to: ~p"/admin/rollout")

      {:error, {:invalid, errors}} ->
        conn
        |> put_flash(:error, first_message(errors))
        |> redirect(to: ~p"/admin/rollout")

      {:error, reason} ->
        refuse(conn, reason)
    end
  end
end
