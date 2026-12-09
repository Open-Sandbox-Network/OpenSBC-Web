defmodule OpenSbc.Directory.Application.ContentLocator do
  @moduledoc false

  @callback sandbox_of_update(update_id :: pos_integer()) ::
              {:ok, pos_integer()} | {:error, :not_found}
  @callback sandbox_of_job(job_id :: pos_integer()) :: {:ok, pos_integer()} | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
