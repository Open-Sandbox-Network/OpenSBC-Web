defmodule OpenSbc.Monitoring.Application.PruneSiteChecks do
  @moduledoc false

  alias OpenSbc.Monitoring.Application.MonitorRepository

  @kept_days 90

  @spec call(DateTime.t()) :: {:ok, non_neg_integer()}
  def call(%DateTime{} = now),
    do: {:ok, MonitorRepository.impl().prune_checks(DateTime.add(now, -@kept_days, :day))}
end
