defmodule OpenSbcWeb.Admin.AccountRestorationController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.Accounts.Application.Admin.{
    CreatePasswordLink,
    RemoveSignInChecks,
    RestoreEmail,
    ShowAccountRestoration
  }

  alias OpenSbcWeb.AccountComponents

  def show(conn, %{"id" => id}), do: render_show(conn, id, %{})

  def update_email(conn, %{"id" => id} = params) do
    email = params |> form_params("restoration") |> Map.get("email")
    client = AccountComponents.request_client(conn)

    case RestoreEmail.call(conn.assigns.viewer, id, email, client) do
      {:error, {:invalid, errors}} ->
        form = form_for(%{"email" => email}, "restoration", errors)
        conn |> put_status(422) |> render_show(id, %{email_form: form})

      result ->
        finish(conn, result, ~p"/admin/users/#{id}/restore", &email_message/1)
    end
  end

  def create_password_link(conn, %{"id" => id}) do
    link_for = fn token -> url(~p"/password/reset/#{token}") end
    client = AccountComponents.request_client(conn)

    case CreatePasswordLink.call(conn.assigns.viewer, id, client, link_for) do
      {:ok, link} -> render_show(conn, id, %{password_link: link})
      {:error, reason} -> refuse(conn, reason)
    end
  end

  def remove_sign_in_checks(conn, %{"id" => id}) do
    client = AccountComponents.request_client(conn)

    case RemoveSignInChecks.call(conn.assigns.viewer, id, client) do
      {:ok, account} ->
        OpenSbcWeb.Endpoint.broadcast("viewer:#{account.id}", "disconnect", %{})

        conn
        |> put_flash(:info, "#{account.username} can now sign in with only a password.")
        |> redirect(to: ~p"/admin/users/#{account.id}/restore")

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp render_show(conn, id, overrides) do
    case ShowAccountRestoration.call(conn.assigns.viewer, id) do
      {:ok, account} ->
        assigns =
          Map.merge(
            %{
              account: account,
              email_form: form_for(%{"email" => account.email}, "restoration"),
              password_link: nil
            },
            overrides
          )

        conn
        |> put_resp_header("cache-control", "no-store")
        |> put_page(page_title: "Restore access for #{account.username}")
        |> render(:show, assigns)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp email_message(%{username: username, email: email}),
    do: "#{username} can now sign in and reset their password with #{email}."
end
