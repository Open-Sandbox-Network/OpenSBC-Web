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
            ) :: :charged | :free_trial | :duplicate | :self_interaction | {:error, term()}
  @callback prune_expired_events(Date.t()) :: non_neg_integer()

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
