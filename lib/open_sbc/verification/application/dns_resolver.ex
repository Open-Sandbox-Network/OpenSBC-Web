defmodule OpenSbc.Verification.Application.DnsResolver do
  @moduledoc false

  @type failure :: :nxdomain | :timeout | :failed

  @callback txt_records(host :: String.t(), timeout_ms :: pos_integer()) ::
              {:ok, [binary()]} | {:error, failure()}
  @callback addresses(host :: String.t(), timeout_ms :: pos_integer()) ::
              {:ok, [:inet.ip_address()]} | {:error, failure()}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
