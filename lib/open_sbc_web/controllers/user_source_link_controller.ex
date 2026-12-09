defmodule OpenSbcWeb.UserSourceLinkController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Profiles.Application.{AddSourceLink, RemoveSourceLink}
  alias OpenSbcWeb.ConnectionsController

  @fields ["url", "forge", "label"]

  def create(conn, params) do
    submitted = link_params(params)

    attributes = %{
      url: submitted["url"],
      forge: submitted["forge"],
      label: submitted["label"]
    }

    case AddSourceLink.call(conn.assigns.viewer, attributes) do
      {:ok, _link} ->
        conn
        |> put_flash(:info, "Link added.")
        |> redirect(to: ~p"/settings/connections")

      {:error, {:invalid, errors}} ->
        ConnectionsController.render_page(
          conn,
          form_for(submitted, "source_link", errors),
          :unprocessable_entity
        )

      {:error, :rate_limited} ->
        conn
        |> put_flash(:error, "You have added many links in a short while. Try again later.")
        |> redirect(to: ~p"/settings/connections")
    end
  end

  def delete(conn, %{"id" => id}) do
    case RemoveSourceLink.call(conn.assigns.viewer, link_id(id)) do
      {:ok, _link_id} ->
        conn
        |> put_flash(:info, "Link removed.")
        |> redirect(to: ~p"/settings/connections")

      {:error, :not_found} ->
        conn
        |> put_flash(:error, "That link was already removed.")
        |> redirect(to: ~p"/settings/connections")
    end
  end

  defp link_params(%{"source_link" => %{} = fields}) do
    Map.new(@fields, fn key ->
      case Map.get(fields, key) do
        value when is_binary(value) -> {key, value}
        _missing -> {key, ""}
      end
    end)
  end

  defp link_params(_params), do: Map.new(@fields, &{&1, ""})

  defp link_id(id) when is_binary(id) do
    case Integer.parse(id) do
      {link_id, ""} -> link_id
      _invalid -> nil
    end
  end

  defp link_id(_id), do: nil
end
