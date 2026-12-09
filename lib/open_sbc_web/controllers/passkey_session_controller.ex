defmodule OpenSbcWeb.PasskeySessionController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.AccountComponents, only: [json_error: 3]

  alias OpenSbc.Accounts.Application.{SignInWithPasskey, StartPasskeySignIn}
  alias OpenSbcWeb.AccountComponents
  alias OpenSbcWeb.Plugs.Viewer

  @too_many_attempts "Too many attempts. Wait a few minutes and try again."

  def options(conn, _params) do
    rp_id = AccountComponents.relying_party().rp_id

    case StartPasskeySignIn.call(rp_id, AccountComponents.request_client(conn)) do
      {:ok, %{challenge: challenge, options: options}} ->
        conn
        |> AccountComponents.put_passkey_challenge(challenge)
        |> json(%{publicKey: options})

      {:error, :rate_limited} ->
        json_error(conn, 429, @too_many_attempts)
    end
  end

  def create(conn, params) do
    {challenge, conn} = AccountComponents.take_passkey_challenge(conn)

    input = %{
      credential_id: params["credential_id"],
      client_data_json: params["client_data_json"],
      authenticator_data: params["authenticator_data"],
      signature: params["signature"],
      user_handle: params["user_handle"]
    }

    result =
      SignInWithPasskey.call(
        challenge,
        input,
        AccountComponents.relying_party(),
        AccountComponents.request_client(conn)
      )

    case result do
      {:ok, user_id} ->
        conn
        |> AccountComponents.put_safe_return_path()
        |> Viewer.sign_in(user_id)

      {:error, :expired} ->
        json_error(conn, 400, "That request expired. Try again.")

      {:error, :rate_limited} ->
        json_error(conn, 429, @too_many_attempts)

      {:error, :rejected} ->
        json_error(
          conn,
          401,
          "That passkey was not accepted. Try another one, or sign in with your password."
        )
    end
  end
end
