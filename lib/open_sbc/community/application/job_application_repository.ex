defmodule OpenSbc.Community.Application.JobApplicationRepository do
  @moduledoc false

  @callback submit(map()) :: {:ok, pos_integer()} | {:error, :duplicate | :storage}
  @callback list_for_job(pos_integer()) :: [map()]
  @callback update_review(pos_integer(), pos_integer(), map()) :: :ok | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
