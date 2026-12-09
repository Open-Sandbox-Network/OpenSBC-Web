defmodule OpenSbc.Accounts.Application.ResetPassword do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{
    AccountTokenStore,
    CheckPasswordResetLink,
    PasswordHasher,
    RecordAuthEvent,
    SessionStore
  }

  alias OpenSbc.Accounts.Domain.{Credentials, LinkToken}
  alias OpenSbc.Protection.Application.CheckRate

  @limit 10
  @window_seconds 900

  @spec call(term(), term(), RecordAuthEvent.client()) ::
          :ok | {:error, :rate_limited | :invalid_token | {:invalid, [{atom(), String.t()}]}}
  def call(token, password_input, client) do
    password = Credentials.password(password_input)

    with :ok <- CheckRate.call("reset-submit", client.ip, @limit, @window_seconds),
         :ok <- usable_link(token),
         :ok <- validate(password),
         {:ok, user_id} <- replace_password(token, password) do
      SessionStore.impl().delete_all_sessions(user_id)
      RecordAuthEvent.call("password-reset", :success, client, user_id: user_id)
      :ok
    end
  end

  defp usable_link(token) do
    case CheckPasswordResetLink.call(token) do
      :ok -> :ok
      {:error, :invalid} -> {:error, :invalid_token}
    end
  end

  defp validate(password) do
    case Credentials.password_problem(password) do
      nil -> :ok
      problem -> {:error, {:invalid, [password: problem]}}
    end
  end

  defp replace_password(token, password) do
    password_hash = PasswordHasher.impl().hash(password)

    case AccountTokenStore.impl().reset_password(LinkToken.digest(token), password_hash) do
      {:ok, user_id} -> {:ok, user_id}
      {:error, :invalid} -> {:error, :invalid_token}
    end
  end
end
