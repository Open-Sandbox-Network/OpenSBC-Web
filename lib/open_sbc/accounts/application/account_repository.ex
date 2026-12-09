defmodule OpenSbc.Accounts.Application.AccountRepository do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Account

  @type new_account :: %{username: String.t(), email: String.t(), password_hash: String.t()}

  @callback get(user_id :: pos_integer()) :: {:ok, Account.t()} | {:error, :not_found}
  @callback find_by_username(String.t()) :: {:ok, Account.t()} | {:error, :not_found}
  @callback find_by_email(String.t()) :: {:ok, Account.t()} | {:error, :not_found}
  @callback email_taken?(email :: String.t(), except_user_id :: pos_integer() | nil) :: boolean()
  @callback create(new_account()) :: {:ok, Account.t()} | {:error, :username_taken | :email_taken}
  @callback update_password(user_id :: pos_integer(), password_hash :: String.t()) :: :ok
  @callback delete(user_id :: pos_integer()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
