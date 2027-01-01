defmodule OpenSbc.Community.Application.JobApplicationNoticeRepository do
  @moduledoc false

  @callback active?(String.t(), DateTime.t()) :: boolean()
  @callback schedule(String.t()) :: {:ok, map()} | {:error, :not_found}
  @callback update(String.t(), map()) :: :ok | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
