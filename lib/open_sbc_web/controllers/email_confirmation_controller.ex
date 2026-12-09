defmodule OpenSbcWeb.EmailConfirmationController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Accounts.Application.ConfirmEmail
  alias OpenSbcWeb.AccountComponents

  def confirm(conn, %{"token" => token}) do
    destination =
      if conn.assigns.viewer, do: ~p"/settings/security" <> "#email", else: ~p"/sign-in"

    case ConfirmEmail.call(token, AccountComponents.request_client(conn)) do
      {:ok, _user_id} ->
        conn
        |> put_flash(:info, "Your email address is confirmed.")
        |> redirect(to: destination)

      {:error, :email_taken} ->
        conn
        |> put_flash(
          :error,
          "That address is already confirmed on another account. Use a different one."
        )
        |> redirect(to: destination)

      {:error, :invalid} ->
        conn
        |> put_flash(
          :error,
          "That confirmation link has expired or was already used. " <>
            "Ask for a new one from your security settings."
        )
        |> redirect(to: destination)
    end
  end
end
