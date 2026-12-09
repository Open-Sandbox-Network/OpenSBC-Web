defmodule OpenSbc.Site.Application.HealthProbe do
  @moduledoc false

  @callback database_reachable?() :: boolean()

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
