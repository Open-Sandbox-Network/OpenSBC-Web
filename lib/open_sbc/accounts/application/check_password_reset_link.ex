defmodule OpenSbc.Accounts.Application.CheckPasswordResetLink do
  @moduledoc false

  alias OpenSbc.Accounts.Application.AccountTokenStore
  alias OpenSbc.Accounts.Domain.LinkToken

  @spec call(term()) :: :ok | {:error, :invalid}
  def call(token) do
    with true <- LinkToken.well_formed?(token),
         {:ok, _token} <-
           AccountTokenStore.impl().find_open(:password_reset, LinkToken.digest(token)) do
      :ok
    else
      _unusable -> {:error, :invalid}
    end
  end
end
