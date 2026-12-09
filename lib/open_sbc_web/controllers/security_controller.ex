defmodule OpenSbcWeb.SecurityController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Accounts.Application.{
    ChangePassword,
    RequestEmailConfirmation,
    ShowSecuritySettings
  }

  alias OpenSbcWeb.AccountComponents
  alias OpenSbcWeb.Plugs.Viewer

  @too_many_attempts "Too many attempts. Wait a few minutes and try again."

  def show(conn, _params), do: render_page(conn, %{}, 200)

  def request_email(conn, params) do
    form_params = AccountComponents.form_params(params, "email")
    link_for = fn token -> url(~p"/email/confirm/#{token}") end
    client = AccountComponents.request_client(conn)

    case RequestEmailConfirmation.call(
           conn.assigns.viewer,
           form_params["email"],
           client,
           link_for
         ) do
      :ok ->
        conn
        |> put_flash(
          :info,
          "We sent a confirmation link to that address. It works for 60 minutes."
        )
        |> redirect(to: ~p"/settings/security" <> "#email")

      {:error, {:invalid, errors}} ->
        render_page(conn, %{email_form: form_for(form_params, "email", errors)}, 422)

      {:error, :rate_limited} ->
        render_page(
          conn,
          %{
            email_form: form_for(form_params, "email"),
            email_error: "You asked for 3 links in the last hour. Wait a while and try again."
          },
          429
        )

      {:error, :delivery_failed} ->
        render_page(
          conn,
          %{
            email_form: form_for(form_params, "email"),
            email_error: "The confirmation email could not be sent. Try again later."
          },
          503
        )
    end
  end

  def update_password(conn, params) do
    form_params = AccountComponents.form_params(params, "password")

    input = %{
      current_password: form_params["current_password"],
      new_password: form_params["new_password"]
    }

    case ChangePassword.call(conn.assigns.viewer, input, AccountComponents.request_client(conn)) do
      :ok ->
        conn
        |> Viewer.sign_out()
        |> put_flash(:info, "Your password has changed. Sign in again with your new password.")
        |> redirect(to: ~p"/sign-in")

      {:error, {:invalid, errors}} ->
        render_page(conn, %{password_form: blank_password_form(errors)}, 422)

      {:error, :rate_limited} ->
        render_page(
          conn,
          %{password_form: blank_password_form([]), password_error: @too_many_attempts},
          429
        )

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp blank_password_form(errors),
    do: form_for(%{"current_password" => "", "new_password" => ""}, "password", errors)

  defp render_page(conn, overrides, status) do
    case ShowSecuritySettings.call(conn.assigns.viewer) do
      {:ok, overview} ->
        assigns =
          Map.merge(
            %{
              overview: overview,
              email_form: form_for(%{}, "email"),
              email_error: nil,
              password_form: form_for(%{}, "password"),
              password_error: nil
            },
            overrides
          )

        conn
        |> put_status(status)
        |> put_page(page_title: "Security")
        |> assign(:scripts, ["passkeys"])
        |> render(:show, assigns)

      {:error, :not_found} ->
        not_found(conn)
    end
  end
end
