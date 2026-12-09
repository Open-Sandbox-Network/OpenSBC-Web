defmodule OpenSbcWeb.SessionController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Accounts.Application.{CompleteSecondFactor, SignIn}
  alias OpenSbc.Accounts.Domain.PendingSignIn
  alias OpenSbcWeb.AccountComponents
  alias OpenSbcWeb.Plugs.Viewer

  @pending_key "pending_sign_in"
  @too_many_attempts "Too many attempts. Wait a few minutes and try again."

  def new(conn, params) do
    conn
    |> remember_return_path(params["next"])
    |> render_sign_in(form_for(%{}, "session"), nil, 200)
  end

  def create(conn, params) do
    form_params = AccountComponents.form_params(params, "session")

    input = %{
      identifier: form_params["identifier"],
      password: form_params["password"],
      human_token: params["cf-turnstile-response"]
    }

    client = AccountComponents.request_client(conn)
    return_to = AccountComponents.safe_return_path(get_session(conn, "return_to"))

    case SignIn.call(input, client, return_to) do
      {:ok, {:signed_in, user_id}} ->
        conn
        |> put_session("return_to", return_to)
        |> Viewer.sign_in(user_id)

      {:ok, {:second_factor_required, pending}} ->
        conn
        |> put_session(@pending_key, PendingSignIn.to_map(pending))
        |> redirect(to: ~p"/sign-in/verify")

      {:error, reason} ->
        form = form_for(Map.put(form_params, "password", ""), "session")
        render_sign_in(conn, form, sign_in_error(reason), error_status(reason))
    end
  end

  def verify_form(conn, _params) do
    case live_pending(conn) do
      {:ok, pending} -> render_verify(conn, pending, blank_verify_form([]), nil, 200)
      :error -> expired(conn)
    end
  end

  def verify(conn, params) do
    form_params = AccountComponents.form_params(params, "verify")

    with {:ok, pending} <- PendingSignIn.from_map(get_session(conn, @pending_key)) do
      input = %{totp_code: form_params["totp_code"], recovery_code: form_params["recovery_code"]}

      case CompleteSecondFactor.call(pending, input, AccountComponents.request_client(conn)) do
        {:ok, user_id} ->
          conn
          |> put_session("return_to", AccountComponents.safe_return_path(pending.return_to))
          |> Viewer.sign_in(user_id)

        {:error, :expired} ->
          expired(conn)

        {:error, {:invalid, errors}} ->
          render_verify(conn, pending, blank_verify_form(errors), nil, 422)

        {:error, :invalid_code} ->
          message =
            "That code did not work. Try the newest code from your app or an unused recovery code."

          render_verify(conn, pending, blank_verify_form([]), message, 422)

        {:error, :rate_limited} ->
          render_verify(conn, pending, blank_verify_form([]), @too_many_attempts, 429)
      end
    else
      :error -> expired(conn)
    end
  end

  def delete(conn, _params) do
    conn
    |> Viewer.sign_out()
    |> put_flash(:info, "You have signed out.")
    |> redirect(to: ~p"/")
  end

  defp remember_return_path(conn, next) when is_binary(next) do
    case AccountComponents.safe_return_path(next) do
      nil -> conn
      path -> put_session(conn, "return_to", path)
    end
  end

  defp remember_return_path(conn, _next), do: conn

  defp render_sign_in(conn, form, error, status) do
    conn
    |> put_status(status)
    |> put_page(page_title: "Sign in")
    |> assign(:captcha, true)
    |> assign(:scripts, ["passkeys"])
    |> render(:new,
      form: form,
      error: error,
      return_to: AccountComponents.safe_return_path(get_session(conn, "return_to")) || "/"
    )
  end

  defp render_verify(conn, pending, form, error, status) do
    conn
    |> put_status(status)
    |> put_page(page_title: "Two-factor check")
    |> render(:verify_form, pending: pending, form: form, error: error)
  end

  defp blank_verify_form(errors),
    do: form_for(%{"totp_code" => "", "recovery_code" => ""}, "verify", errors)

  defp live_pending(conn) do
    with {:ok, pending} <- PendingSignIn.from_map(get_session(conn, @pending_key)),
         false <- PendingSignIn.expired?(pending, System.system_time(:second)) do
      {:ok, pending}
    else
      _expired -> :error
    end
  end

  defp expired(conn) do
    conn
    |> delete_session(@pending_key)
    |> put_flash(:error, "That sign-in took too long. Enter your password again.")
    |> redirect(to: ~p"/sign-in")
  end

  defp sign_in_error(:invalid_credentials),
    do: "Those details do not match an account. Check them and try again."

  defp sign_in_error(:human_check_failed), do: "Complete the check below and try again."
  defp sign_in_error(:rate_limited), do: @too_many_attempts

  defp error_status(:rate_limited), do: 429
  defp error_status(_reason), do: 422
end
