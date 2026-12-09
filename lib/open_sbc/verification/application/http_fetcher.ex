defmodule OpenSbc.Verification.Application.HttpFetcher do
  @moduledoc false

  @type request :: %{
          host: String.t(),
          address: :inet.ip_address(),
          path: String.t(),
          max_bytes: pos_integer(),
          timeout_ms: pos_integer()
        }

  @type response :: %{status: pos_integer(), location: String.t() | nil, body: binary()}

  @type failure :: :timeout | :tls | :refused | :closed | :connect_failed | :protocol | :too_large

  @callback get(request()) :: {:ok, response()} | {:error, failure()}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
