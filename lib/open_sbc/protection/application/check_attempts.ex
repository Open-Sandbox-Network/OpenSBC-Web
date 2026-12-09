defmodule OpenSbc.Protection.Application.CheckAttempts do
  @moduledoc false

  alias OpenSbc.Protection.Application.RateLimiter

  @spec call(String.t(), String.t() | integer() | nil, pos_integer(), pos_integer()) ::
          :ok | {:error, :rate_limited}
  def call(_bucket, nil, _limit, _window_seconds), do: :ok

  def call(bucket, key, limit, window_seconds) do
    if RateLimiter.impl().within?(bucket, to_string(key), limit, window_seconds),
      do: :ok,
      else: {:error, :rate_limited}
  end
end
