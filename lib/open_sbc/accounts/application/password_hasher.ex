defmodule OpenSbc.Accounts.Application.PasswordHasher do
  @moduledoc false

  @callback hash(password :: String.t()) :: String.t()
  @callback verify(password :: String.t(), stored_hash :: String.t()) :: boolean()
  @callback simulate_verify() :: false

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
