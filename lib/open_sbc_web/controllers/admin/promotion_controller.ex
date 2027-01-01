defmodule OpenSbcWeb.Admin.PromotionController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.Advertising.Application.ManagePromotions

  require Logger

  def index(conn, params) do
    page = page_number(params)

    with {:ok, house_ads} <- ManagePromotions.house_ads(conn.assigns.viewer),
         {:ok, campaigns} <- ManagePromotions.campaigns(conn.assigns.viewer, page) do
      conn
      |> put_page(page_title: "Promotions")
      |> render(:index,
        house_ads: house_ads,
        campaigns: Enum.take(campaigns, 50),
        page: page,
        has_next: length(campaigns) > 50
      )
    else
      {:error, reason} -> refuse(conn, reason)
    end
  end

  def create_house_ad(conn, params) do
    result = ManagePromotions.create_house_ad(conn.assigns.viewer, form_params(params, "ad"))
    finish_action(conn, result, "House promotion created.")
  end

  def update_house_ad(conn, %{"id" => id} = params) do
    result = ManagePromotions.update_house_ad(conn.assigns.viewer, id, form_params(params, "ad"))
    finish_action(conn, result, "House promotion saved.")
  end

  def suspend(conn, %{"id" => id, "suspended" => value}) when value in ["true", "false"] do
    result = ManagePromotions.set_suspended(conn.assigns.viewer, id, value == "true")

    finish_action(
      conn,
      result,
      if(value == "true", do: "Campaign suspended.", else: "Campaign reinstated.")
    )
  end

  def suspend(conn, _params), do: not_found(conn)

  defp finish_action(conn, :ok, message),
    do: conn |> put_flash(:info, message) |> redirect(to: ~p"/admin/promotions")

  defp finish_action(conn, {:error, {:invalid, errors}}, _message),
    do: conn |> put_flash(:error, first_message(errors)) |> redirect(to: ~p"/admin/promotions")

  defp finish_action(conn, {:error, %Ecto.Changeset{}}, _message) do
    Logger.error("Failed to save a house promotion")

    conn
    |> put_flash(:error, "The promotion could not be saved.")
    |> redirect(to: ~p"/admin/promotions")
  end

  defp finish_action(conn, {:error, reason}, _message), do: refuse(conn, reason)
end
