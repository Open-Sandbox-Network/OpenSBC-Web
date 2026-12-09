defmodule OpenSbcWeb.RegistrationController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Accounts.Application.RegisterAccount
  alias OpenSbcWeb.AccountComponents
  alias OpenSbcWeb.Plugs.Viewer

  def new(conn, _params), do: render_form(conn, form_for(%{}, "account"), nil, 200)

  def create(conn, params) do
    form_params = AccountComponents.form_params(params, "account")

    input = %{
      username: form_params["username"],
      email: form_params["email"],
      password: form_params["password"],
      human_token: params["cf-turnstile-response"]
    }

    link_for = fn token -> url(~p"/email/confirm/#{token}") end

    case RegisterAccount.call(input, AccountComponents.request_client(conn), link_for) do
      {:ok, %{user_id: user_id, email_sent: true}} ->
        conn
        |> put_flash(
          :info,
          "Welcome to OpenSBC. Open the link we emailed you to confirm your address."
        )
        |> AccountComponents.put_safe_return_path()
        |> Viewer.sign_in(user_id)

      {:ok, %{user_id: user_id, email_sent: false}} ->
        conn
        |> put_flash(
          :error,
          "Your account is ready, but the confirmation email could not be sent. " <>
            "Send it again from your security settings."
        )
        |> AccountComponents.put_safe_return_path()
        |> Viewer.sign_in(user_id)

      {:error, {:invalid, errors}} ->
        render_form(conn, form_for(without_password(form_params), "account", errors), nil, 422)

      {:error, :human_check_failed} ->
        render_form(
          conn,
          form_for(without_password(form_params), "account"),
          "Complete the check below and try again.",
          422
        )

      {:error, :rate_limited} ->
        render_form(
          conn,
          form_for(without_password(form_params), "account"),
          "Too many accounts were created from your connection. Try again in an hour.",
          429
        )
    end
  end

  defp without_password(form_params), do: Map.put(form_params, "password", "")

  defp render_form(conn, form, error, status) do
    conn
    |> put_status(status)
    |> put_page(page_title: "Create an account")
    |> assign(:captcha, true)
    |> render(:new, form: form, error: error)
  end
end
