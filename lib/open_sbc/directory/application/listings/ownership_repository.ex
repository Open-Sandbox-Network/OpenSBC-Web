defmodule OpenSbc.Directory.Application.Listings.OwnershipRepository do
  @moduledoc false

  @callback transfer(
              sandbox_id :: pos_integer(),
              from_user_id :: pos_integer(),
              to_user_id :: pos_integer(),
              DateTime.t()
            ) :: :ok | {:error, :owner_changed}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
