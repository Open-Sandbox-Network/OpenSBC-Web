defmodule OpenSbc.Accounts.Application.CheckCurrentPassword do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{AccountRepository, PasswordHasher}
  alias OpenSbc.Accounts.Domain.{Account, Credentials}
  alias OpenSbc.Protection.Application.{CheckAttempts, ClearAttempts, RecordFailedAttempt}

  @bucket "password-check"
  @limit 10
  @window_seconds 900

  @spec call(pos_integer(), term(), atom()) ::
          {:ok, Account.t()}
          | {:error, :rate_limited | :not_found | {:invalid, [{atom(), String.t()}]}}
  def call(user_id, password_input, field) do
    password = Credentials.password(password_input)

    with :ok <- CheckAttempts.call(@bucket, user_id, @limit, @window_seconds),
         {:ok, account} <- AccountRepository.impl().get(user_id) do
      if Credentials.usable_password?(password) and
           PasswordHasher.impl().verify(password, account.password_hash) do
        ClearAttempts.call(@bucket, user_id)
        {:ok, account}
      else
        RecordFailedAttempt.call(@bucket, user_id, @limit, @window_seconds)
        {:error, {:invalid, [{field, "That password is not right."}]}}
      end
    end
  end
end
