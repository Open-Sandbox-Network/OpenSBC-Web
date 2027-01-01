defmodule OpenSbc.Community.Application.JobApplicationRepository do
  @moduledoc false

  @callback stage(map(), String.t(), DateTime.t()) :: :ok | {:error, :storage}
  @callback confirm(String.t(), DateTime.t()) ::
              {:ok, pos_integer()} | {:error, :invalid | :storage}
  @callback delete_pending(String.t()) :: :ok
  @callback prune_pending(DateTime.t()) :: non_neg_integer()
  @callback list_for_job(pos_integer()) :: [map()]
  @callback update_review(pos_integer(), pos_integer(), map()) :: :ok | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
