defmodule OpenSbc.Protection.Application.RateLimiter do
  @moduledoc false

  @callback hit(
              bucket :: String.t(),
              key :: String.t(),
              limit :: pos_integer(),
              window_seconds :: pos_integer()
            ) ::
              :ok | {:error, :rate_limited}

  @callback within?(
              bucket :: String.t(),
              key :: String.t(),
              limit :: pos_integer(),
              window_seconds :: pos_integer()
            ) :: boolean()

  @callback reset(bucket :: String.t(), key :: String.t()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end

defmodule OpenSbc.Protection.Application.HumanCheck do
  @moduledoc false

  @callback verify(response_token :: String.t() | nil, remote_ip :: String.t() | nil) ::
              :ok | {:error, :failed | :unavailable}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
