defmodule OpenSbc.Directory.Application.Listings.TransferOwnership do
  @moduledoc false

  alias OpenSbc.Directory.Application.Listings.OwnershipRepository

  @spec call(pos_integer(), pos_integer(), pos_integer(), DateTime.t()) ::
          :ok | {:error, :owner_changed}
  def call(sandbox_id, from_user_id, to_user_id, %DateTime{} = now),
    do:
      OwnershipRepository.impl().transfer(
        sandbox_id,
        from_user_id,
        to_user_id,
        DateTime.truncate(now, :second)
      )
end
