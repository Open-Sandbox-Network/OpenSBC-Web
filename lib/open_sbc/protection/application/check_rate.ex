defmodule OpenSbc.Protection.Application.CheckRate do
  @moduledoc false

  alias OpenSbc.Protection.Application.RateLimiter

  @spec call(String.t(), String.t() | integer() | nil, pos_integer(), pos_integer()) ::
          :ok | {:error, :rate_limited}
  def call(_bucket, nil, _limit, _window_seconds), do: :ok

  def call(bucket, key, limit, window_seconds) do
    RateLimiter.impl().hit(bucket, to_string(key), limit, window_seconds)
  end
end
