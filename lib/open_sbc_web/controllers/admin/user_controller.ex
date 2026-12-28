defmodule OpenSbcWeb.Admin.UserController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.Accounts.Application.Admin.{
    ChangeUserRole,
    DeleteUser,
    FetchUserDetail,
    PreviewUserDeletion,
    SearchUsers,
    SetInitiativeMember,
    SetListingLimit,
    SetSuggestionsBan
  }

  def index(conn, params) do
    case SearchUsers.call(conn.assigns.viewer, params["q"], page_number(params)) do
      {:ok, result} ->
        conn
        |> put_page(page_title: "Users")
        |> render(:index, result: result, query_params: query_params(result.query))

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def show(conn, %{"id" => id}), do: render_show(conn, id, nil, [])

  def update(conn, %{"id" => id} = params) do
    viewer = conn.assigns.viewer
    to = ~p"/admin/users/#{id}"

    case Map.get(params, "change") do
      "role" ->
        finish(conn, ChangeUserRole.call(viewer, id, params["role"]), to, &role_message/1)

      "initiative" ->
        result = SetInitiativeMember.call(viewer, id, params["value"] == "true")
        finish(conn, result, to, &initiative_message/1)

      "suggestions" ->
        result = SetSuggestionsBan.call(viewer, id, params["value"] == "true")
        finish(conn, result, to, &suggestions_message/1)

      "listing_limit" ->
        update_limit(conn, id, params |> form_params("limit") |> Map.get("listing_limit"))

      _other ->
        conn
        |> put_flash(:error, "Choose what to change and try again.")
        |> redirect(to: to)
    end
  end

  def confirm_delete(conn, %{"id" => id}) do
    case PreviewUserDeletion.call(conn.assigns.viewer, id) do
      {:ok, preview} ->
        conn
        |> put_page(page_title: "Delete #{preview.user.username}")
        |> render(:confirm_delete, preview: preview)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def delete(conn, %{"id" => id}) do
    case DeleteUser.call(conn.assigns.viewer, id) do
      {:ok, deleted} ->
        OpenSbcWeb.Endpoint.broadcast("viewer:#{deleted.id}", "disconnect", %{})

        conn
        |> put_flash(:info, "The account #{deleted.username} was deleted.")
        |> redirect(to: ~p"/admin/users")

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp update_limit(conn, id, input) do
    case SetListingLimit.call(conn.assigns.viewer, id, input) do
      {:ok, _result} ->
        conn
        |> put_flash(:info, "Sandbox limit saved.")
        |> redirect(to: ~p"/admin/users/#{id}")

      {:error, {:invalid, errors}} ->
        conn
        |> put_status(422)
        |> render_show(id, input, errors)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp render_show(conn, id, limit_input, errors) do
    case FetchUserDetail.call(conn.assigns.viewer, id) do
      {:ok, detail} ->
        limit_value = if is_binary(limit_input), do: limit_input, else: detail.limit.custom

        conn
        |> put_page(page_title: detail.user.username)
        |> render(:show,
          detail: detail,
          limit_form: form_for(%{"listing_limit" => limit_value}, "limit", errors)
        )

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp query_params(""), do: %{}
  defp query_params(query), do: %{"q" => query}

  defp role_message(%{username: username, role: :admin}),
    do: "#{username} is now an administrator."

  defp role_message(%{username: username, role: :support_agent}),
    do: "#{username} is now a support agent."

  defp role_message(%{username: username}), do: "#{username} now has the user role."

  defp initiative_message(%{username: username, member: true}),
    do: "#{username} now shows the OpenSBC Initiative badge."

  defp initiative_message(%{username: username}),
    do: "#{username} no longer shows the OpenSBC Initiative badge."

  defp suggestions_message(%{username: username, banned: true}),
    do: "#{username} can no longer send suggestions."

  defp suggestions_message(%{username: username}),
    do: "#{username} can send suggestions again."
end
