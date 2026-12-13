defmodule OpenSbcWeb.RecordSignController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.AccountComponents, only: [json_error: 3]

  alias OpenSbc.Records.Application.{ShowDraft, SignDraft}
  alias OpenSbcWeb.AccountComponents

  @too_many_attempts "Too many attempts. Wait a few minutes and try again."

  def show(conn, %{"token" => token}) do
    render_draft(conn, token, nil)
  end

  def sign_with_code(conn, %{"token" => token} = params) do
    code = get_in(params, ["confirm", "code"])
    client = AccountComponents.request_client(conn)

    case SignDraft.with_code(conn.assigns.viewer, token, code, client, DateTime.utc_now()) do
      {:ok, outcome} ->
        conn
        |> put_flash(:info, outcome_notice(outcome))
        |> redirect(to: outcome_location(outcome))

      {:error, :invalid_code} ->
        conn
        |> put_status(:unprocessable_entity)
        |> render_draft(
          token,
          "That code was not accepted. Check your authenticator app and try again."
        )

      {:error, :rate_limited} ->
        conn |> put_status(:too_many_requests) |> render_draft(token, @too_many_attempts)

      {:error, :no_authenticator} ->
        conn
        |> put_status(:unprocessable_entity)
        |> render_draft(token, "Use your passkey instead.")

      {:error, reason} ->
        failure(conn, reason)
    end
  end

  def passkey_options(conn, %{"token" => token}) do
    rp_id = AccountComponents.relying_party().rp_id
    client = AccountComponents.request_client(conn)

    case SignDraft.start_passkey(conn.assigns.viewer, token, rp_id, client, DateTime.utc_now()) do
      {:ok, %{challenge: challenge, options: options}} ->
        conn
        |> AccountComponents.put_passkey_challenge(challenge)
        |> json(%{publicKey: options})

      {:error, :rate_limited} ->
        json_error(conn, 429, @too_many_attempts)

      {:error, :no_passkey} ->
        json_error(conn, 400, "Your account has no passkey. Use your authenticator app instead.")

      {:error, _reason} ->
        json_error(conn, 404, "This signing request has expired. Start again.")
    end
  end

  def sign_with_passkey(conn, %{"token" => token} = params) do
    {challenge, conn} = AccountComponents.take_passkey_challenge(conn)

    input = %{
      credential_id: params["credential_id"],
      client_data_json: params["client_data_json"],
      authenticator_data: params["authenticator_data"],
      signature: params["signature"]
    }

    result =
      SignDraft.with_passkey(
        conn.assigns.viewer,
        token,
        challenge,
        input,
        AccountComponents.relying_party(),
        AccountComponents.request_client(conn),
        DateTime.utc_now()
      )

    case result do
      {:ok, outcome} ->
        conn
        |> put_flash(:info, outcome_notice(outcome))
        |> json(%{location: outcome_location(outcome)})

      {:error, :expired} ->
        json_error(conn, 400, "That request expired. Try again.")

      {:error, :rate_limited} ->
        json_error(conn, 429, @too_many_attempts)

      {:error, :rejected} ->
        json_error(conn, 401, "That passkey was not accepted. Try another one.")

      {:error, :owner_changed} ->
        json_error(
          conn,
          409,
          "The owner changed before you signed, so the transfer was cancelled."
        )

      {:error, :already_pending} ->
        json_error(conn, 409, "This sandbox already has a transfer waiting to be accepted.")

      {:error, {:invalid, [{_field, message} | _rest]}} ->
        json_error(conn, 409, message)

      {:error, _reason} ->
        json_error(conn, 404, "This signing request has expired. Start again.")
    end
  end

  defp render_draft(conn, token, error) do
    case ShowDraft.call(conn.assigns.viewer, token, DateTime.utc_now()) do
      {:ok, view} ->
        conn
        |> assign(:scripts, ["passkeys"])
        |> put_page(page_title: "Sign · Records")
        |> render(:show, view: view, error: error, form: form_for(%{}, "confirm"))

      {:error, :not_found} ->
        failure(conn, :not_found)
    end
  end

  defp failure(conn, :forbidden), do: forbidden(conn)

  defp failure(conn, :owner_changed) do
    conn
    |> put_flash(:error, "The owner changed before you signed, so the transfer was cancelled.")
    |> redirect(to: ~p"/manage")
  end

  defp failure(conn, {:invalid, [{_field, message} | _rest]}) do
    conn
    |> put_flash(:error, message)
    |> redirect(to: ~p"/manage")
  end

  defp failure(conn, :already_pending) do
    conn
    |> put_flash(:error, "This sandbox already has a transfer waiting to be accepted.")
    |> redirect(to: ~p"/manage")
  end

  defp failure(conn, _reason) do
    conn
    |> put_flash(:error, "This signing request has expired. Start again.")
    |> redirect(to: ~p"/records")
  end

  defp outcome_location({:entry, entry}), do: ~p"/records/#{entry.id}"
  defp outcome_location({:transfer_started, transfer}), do: ~p"/manage/#{transfer.sandbox_slug}"
  defp outcome_location({:deleted, entry}), do: ~p"/records/#{entry.id}"

  defp outcome_notice({:entry, _entry}), do: "Signed and added to Records."

  defp outcome_notice({:deleted, entry}),
    do: "#{entry.sandbox_name} was deleted. Its records stay public."

  defp outcome_notice({:transfer_started, transfer}),
    do: "Transfer started. @#{transfer.to_username} has 7 days to accept it."
end
