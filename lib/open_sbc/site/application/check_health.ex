defmodule OpenSbc.Site.Application.CheckHealth do
  @moduledoc false

  alias OpenSbc.Site.Application.HealthProbe

  @spec call() :: :ok | {:error, :database_unreachable}
  def call do
    if HealthProbe.impl().database_reachable?(), do: :ok, else: {:error, :database_unreachable}
  end
end
