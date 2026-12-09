defmodule OpenSbc.Protection.Application.ClearAttempts do
  @moduledoc false

  alias OpenSbc.Protection.Application.RateLimiter

  @spec call(String.t(), String.t() | integer() | nil) :: :ok
  def call(_bucket, nil), do: :ok
  def call(bucket, key), do: RateLimiter.impl().reset(bucket, to_string(key))
end
