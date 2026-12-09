defmodule OpenSbc.Monitoring.Application.SiteProber do
  @moduledoc false

  alias OpenSbc.Monitoring.Domain.Probe

  @callback probe(url :: String.t(), timeout_ms :: pos_integer()) :: Probe.result()

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
