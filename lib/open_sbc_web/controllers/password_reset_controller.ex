defmodule OpenSbcWeb.PasswordResetController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Accounts.Application.{CheckPasswordResetLink, RequestPasswordReset, ResetPassword}
  alias OpenSbcWeb.AccountComponents

  def new(conn, _params), do: render_request(conn, form_for(%{}, "reset"), nil, 200)

  def create(conn, params) do
    form_params = AccountComponents.form_params(params, "reset")
    input = %{email: form_params["email"], human_token: params["cf-turnstile-response"]}
    link_for = fn token -> url(~p"/password/reset/#{token}") end

    case RequestPasswordReset.call(input, AccountComponents.request_client(conn), link_for) do
      :ok ->
        conn
        |> put_flash(
          :info,
          "If that address is confirmed on an account, a reset link is on its way. " <>
            "It works for 30 minutes."
        )
        |> redirect(to: ~p"/password/forgot")

      {:error, :human_check_failed} ->
        message = "Complete the check below and try again."
        render_request(conn, form_for(form_params, "reset"), message, 422)

      {:error, :rate_limited} ->
        message = "Too many reset requests. Wait an hour and try again."
        render_request(conn, form_for(form_params, "reset"), message, 429)
    end
  end

  def edit(conn, %{"token" => token}) do
    case CheckPasswordResetLink.call(token) do
      :ok -> render_reset(conn, token, form_for(%{}, "reset"), nil, 200)
      {:error, :invalid} -> unusable_link(conn)
    end
  end

  def update(conn, %{"token" => token} = params) do
    form_params = AccountComponents.form_params(params, "reset")

    case ResetPassword.call(
           token,
           form_params["password"],
           AccountComponents.request_client(conn)
         ) do
      :ok ->
        conn
        |> put_flash(:info, "Your password has changed. Sign in with your new password.")
        |> redirect(to: ~p"/sign-in")

      {:error, :invalid_token} ->
        unusable_link(conn)

      {:error, {:invalid, errors}} ->
        render_reset(conn, token, form_for(%{"password" => ""}, "reset", errors), nil, 422)

      {:error, :rate_limited} ->
        message = "Too many attempts. Wait a few minutes and try again."
        render_reset(conn, token, form_for(%{"password" => ""}, "reset"), message, 429)
    end
  end

  defp unusable_link(conn) do
    conn
    |> put_flash(:error, "That reset link has expired or was already used. Ask for a new one.")
    |> redirect(to: ~p"/password/forgot")
  end

  defp render_request(conn, form, error, status) do
    conn
    |> put_status(status)
    |> put_page(page_title: "Reset your password")
    |> assign(:captcha, true)
    |> render(:new, form: form, error: error)
  end

  defp render_reset(conn, token, form, error, status) do
    conn
    |> put_status(status)
    |> put_page(page_title: "Choose a new password")
    |> render(:edit, token: token, form: form, error: error)
  end
end
