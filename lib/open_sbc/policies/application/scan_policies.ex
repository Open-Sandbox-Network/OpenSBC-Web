defmodule OpenSbc.Policies.Application.ScanPolicies do
  @moduledoc false

  alias OpenSbc.Policies.Application.{PolicyRepository, ScanSandboxPolicies}

  @max_concurrency 4
  @site_timeout_ms 120_000

  @spec call(DateTime.t()) :: {:ok, %{scanned: non_neg_integer(), changed: non_neg_integer()}}
  def call(%DateTime{} = now) do
    outcomes =
      PolicyRepository.impl().sites_to_scan()
      |> Task.async_stream(&ScanSandboxPolicies.call(&1, now),
        max_concurrency: @max_concurrency,
        timeout: @site_timeout_ms,
        on_timeout: :kill_task
      )
      |> Enum.flat_map(fn
        {:ok, outcomes} -> Map.values(outcomes)
        {:exit, _reason} -> []
      end)

    {:ok, %{scanned: length(outcomes), changed: Enum.count(outcomes, &(&1 == :changed))}}
  end
end
