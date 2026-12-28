defmodule OpenSbc.Advertising.Application.WalletRepository do
  @moduledoc false

  @callback balance(pos_integer()) :: map()
  @callback credit_topup(pos_integer(), String.t(), pos_integer()) :: :ok | {:error, term()}

  @callback record_usage(
              pos_integer(),
              String.t(),
              String.t(),
              Date.t(),
              pos_integer() | nil,
              pos_integer(),
              pos_integer(),
              pos_integer()
            ) :: :charged | :duplicate | :self_interaction | {:error, term()}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
