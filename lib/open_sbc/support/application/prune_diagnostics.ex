defmodule OpenSbc.Support.Application.PruneDiagnostics do
  @moduledoc false

  alias OpenSbc.Support.Application.SupportRepository

  def call(%DateTime{} = now) do
    cutoff = DateTime.add(now, -30, :day)
    {:ok, SupportRepository.impl().prune_diagnostics(cutoff)}
  end
end
