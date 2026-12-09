defmodule OpenSbc.Site.Infrastructure.EctoHealthProbe do
  @moduledoc false

  @behaviour OpenSbc.Site.Application.HealthProbe

  @impl true
  def database_reachable? do
    match?({:ok, _result}, Ecto.Adapters.SQL.query(OpenSbc.Repo, "SELECT 1", [], timeout: 2_000))
  rescue
    _exception -> false
  end
end
