defmodule OpenSbc.Directory.Application.Listings.ListingDeletionRepository do
  @moduledoc false

  @callback transaction((-> {:ok, term()} | {:error, term()})) :: {:ok, term()} | {:error, term()}
  @callback delete(sandbox_id :: pos_integer()) :: :ok | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
