defmodule OpenSbc.Monitoring.Application.FetchStatusBadge do
  @moduledoc false

  alias OpenSbc.Monitoring.Application.MonitorRepository
  alias OpenSbc.Monitoring.Domain.SiteState

  @spec call(String.t()) :: {:ok, SiteState.state()} | {:error, :not_found}
  def call(sandbox_id) when is_binary(sandbox_id) do
    case Integer.parse(sandbox_id) do
      {id, ""} when id > 0 -> MonitorRepository.impl().published_state(id)
      _invalid -> {:error, :not_found}
    end
  end
end
