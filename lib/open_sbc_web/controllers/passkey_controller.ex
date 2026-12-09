defmodule OpenSbcWeb.PasskeyController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.AccountComponents, only: [json_error: 3]

  alias OpenSbc.Accounts.Application.{RegisterPasskey, RemovePasskey, StartPasskeyRegistration}
  alias OpenSbcWeb.AccountComponents

  @too_many_attempts "Too many attempts. Wait a few minutes and try again."
  @limit_reached "You can have up to 10 passkeys. Remove one first."

  def options(conn, _params) do
    rp_id = AccountComponents.relying_party().rp_id
    client = AccountComponents.request_client(conn)

    case StartPasskeyRegistration.call(conn.assigns.viewer, rp_id, client) do
      {:ok, %{challenge: challenge, options: options}} ->
        conn
        |> AccountComponents.put_passkey_challenge(challenge)
        |> json(%{publicKey: options})

      {:error, :rate_limited} ->
        json_error(conn, 429, @too_many_attempts)

      {:error, :limit_reached} ->
        json_error(conn, 409, @limit_reached)
    end
  end

  def create(conn, params) do
    {challenge, conn} = AccountComponents.take_passkey_challenge(conn)

    input = %{
      name: params["name"],
      client_data_json: params["client_data_json"],
      attestation_object: params["attestation_object"],
      transports: params["transports"]
    }

    result =
      RegisterPasskey.call(
        conn.assigns.viewer,
        challenge,
        input,
        AccountComponents.relying_party(),
        AccountComponents.request_client(conn)
      )

    case result do
      {:ok, _passkey} ->
        conn
        |> fetch_flash()
        |> put_flash(:info, "Passkey added.")
        |> redirect(to: ~p"/settings/security" <> "#passkeys")

      {:error, :expired} ->
        json_error(conn, 400, "That request expired. Try again.")

      {:error, :limit_reached} ->
        json_error(conn, 409, @limit_reached)

      {:error, :duplicate} ->
        json_error(conn, 409, "That passkey is already on your account.")

      {:error, {:rejected, _reason}} ->
        json_error(conn, 422, "Your passkey could not be checked. Try again.")
    end
  end

  def delete(conn, %{"id" => id}) do
    case RemovePasskey.call(conn.assigns.viewer, id, AccountComponents.request_client(conn)) do
      :ok ->
        conn
        |> put_flash(:info, "Passkey removed.")
        |> redirect(to: ~p"/settings/security" <> "#passkeys")

      {:error, :not_found} ->
        conn
        |> put_flash(:error, "That passkey is no longer on your account.")
        |> redirect(to: ~p"/settings/security" <> "#passkeys")
    end
  end
end
