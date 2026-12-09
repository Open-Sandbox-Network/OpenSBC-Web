defmodule OpenSbcWeb.TwoFactorController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Accounts.Application.{
    ConfirmTotpEnrolment,
    RegenerateRecoveryCodes,
    ShowTwoFactorSettings,
    StartTotpEnrolment,
    TurnOffTotp
  }

  alias OpenSbcWeb.AccountComponents
  alias OpenSbcWeb.Plugs.Viewer

  @too_many_attempts "Too many attempts. Wait a few minutes and try again."

  def new(conn, _params) do
    case ShowTwoFactorSettings.call(conn.assigns.viewer) do
      {:ok, {:enrolling, enrolment}} ->
        render_enrolment(conn, enrolment, blank_code_form([]), nil, 200)

      {:ok, {:enabled, codes_left}} ->
        render_management(conn, codes_left, %{}, 200)

      {:error, :not_started} ->
        redirect(conn, to: security_path())
    end
  end

  def create(conn, _params) do
    case StartTotpEnrolment.call(conn.assigns.viewer) do
      :ok ->
        redirect(conn, to: ~p"/settings/two-factor")

      {:error, :already_enabled} ->
        conn
        |> put_flash(:info, "Two-factor authentication is already on.")
        |> redirect(to: ~p"/settings/two-factor")

      {:error, :rate_limited} ->
        conn
        |> put_flash(
          :error,
          "You started setting up too many times in the last hour. Try again later."
        )
        |> redirect(to: security_path())
    end
  end

  def confirm(conn, params) do
    form_params = AccountComponents.form_params(params, "totp")
    viewer = conn.assigns.viewer
    client = AccountComponents.request_client(conn)

    case ConfirmTotpEnrolment.call(
           viewer,
           form_params["code"],
           Viewer.session_token(conn),
           client
         ) do
      {:ok, codes} ->
        render_codes(conn, codes)

      {:error, :invalid_code} ->
        message = "That code did not work. Check the time on your device and try the newest code."
        enrolment_error(conn, message, 422)

      {:error, :rate_limited} ->
        enrolment_error(conn, @too_many_attempts, 429)

      {:error, :already_enabled} ->
        redirect(conn, to: ~p"/settings/two-factor")

      {:error, :not_started} ->
        redirect(conn, to: security_path())
    end
  end

  def delete(conn, params) do
    form_params = AccountComponents.form_params(params, "disable")
    input = %{password: form_params["password"], code: form_params["code"]}
    client = AccountComponents.request_client(conn)

    case TurnOffTotp.call(conn.assigns.viewer, input, Viewer.session_token(conn), client) do
      :ok ->
        conn
        |> put_flash(:info, "Two-factor authentication is off.")
        |> redirect(to: security_path())

      {:error, {:invalid, errors}} ->
        form = form_for(%{"password" => "", "code" => ""}, "disable", errors)
        management_error(conn, %{disable_form: form}, 422)

      {:error, :rate_limited} ->
        management_error(conn, %{disable_error: @too_many_attempts}, 429)

      {:error, :not_enabled} ->
        redirect(conn, to: security_path())

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def regenerate_codes(conn, params) do
    form_params = AccountComponents.form_params(params, "codes")
    client = AccountComponents.request_client(conn)

    case RegenerateRecoveryCodes.call(conn.assigns.viewer, form_params["password"], client) do
      {:ok, codes} ->
        render_codes(conn, codes)

      {:error, {:invalid, errors}} ->
        management_error(conn, %{codes_form: form_for(%{"password" => ""}, "codes", errors)}, 422)

      {:error, :rate_limited} ->
        management_error(conn, %{codes_error: @too_many_attempts}, 429)

      {:error, :not_enabled} ->
        redirect(conn, to: security_path())

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp security_path, do: ~p"/settings/security" <> "#two-factor"

  defp blank_code_form(errors), do: form_for(%{"code" => ""}, "totp", errors)

  defp enrolment_error(conn, message, status) do
    case ShowTwoFactorSettings.call(conn.assigns.viewer) do
      {:ok, {:enrolling, enrolment}} ->
        render_enrolment(conn, enrolment, blank_code_form([]), message, status)

      _not_enrolling ->
        redirect(conn, to: ~p"/settings/two-factor")
    end
  end

  defp management_error(conn, overrides, status) do
    case ShowTwoFactorSettings.call(conn.assigns.viewer) do
      {:ok, {:enabled, codes_left}} -> render_management(conn, codes_left, overrides, status)
      _not_enabled -> redirect(conn, to: security_path())
    end
  end

  defp render_enrolment(conn, enrolment, form, error, status) do
    conn
    |> put_status(status)
    |> put_resp_header("cache-control", "no-store")
    |> put_page(page_title: "Set up two-factor authentication")
    |> render(:enrol, enrolment: enrolment, form: form, error: error)
  end

  defp render_management(conn, codes_left, overrides, status) do
    assigns =
      Map.merge(
        %{
          codes_left: codes_left,
          codes_form: form_for(%{}, "codes"),
          codes_error: nil,
          disable_form: form_for(%{}, "disable"),
          disable_error: nil
        },
        overrides
      )

    conn
    |> put_status(status)
    |> put_page(page_title: "Two-factor authentication")
    |> render(:manage, assigns)
  end

  defp render_codes(conn, codes) do
    conn
    |> put_resp_header("cache-control", "no-store")
    |> put_page(page_title: "Your recovery codes")
    |> render(:recovery_codes, codes: codes)
  end
end
