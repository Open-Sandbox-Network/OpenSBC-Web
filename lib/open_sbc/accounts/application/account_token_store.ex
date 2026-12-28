defmodule OpenSbc.Accounts.Application.AccountTokenStore do
  @moduledoc false

  @type purpose :: :email_verification | :password_reset

  @callback issue(
              purpose(),
              user_id :: pos_integer(),
              sent_to :: String.t() | nil,
              token_digest :: String.t(),
              expires_at :: DateTime.t()
            ) :: :ok
  @callback find_open(purpose(), token_digest :: String.t()) ::
              {:ok, %{user_id: pos_integer(), sent_to: String.t() | nil}} | {:error, :invalid}
  @callback confirm_email(token_digest :: String.t()) ::
              {:ok, pos_integer()} | {:error, :invalid | :email_taken}
  @callback restore_email(user_id :: pos_integer(), email :: String.t()) ::
              {:ok, pos_integer()} | {:error, :email_taken}
  @callback reset_password(token_digest :: String.t(), password_hash :: String.t()) ::
              {:ok, pos_integer()} | {:error, :invalid}
  @callback pending_email(user_id :: pos_integer()) :: String.t() | nil

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
