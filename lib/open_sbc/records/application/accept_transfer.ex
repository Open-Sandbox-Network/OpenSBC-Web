defmodule OpenSbc.Records.Application.AcceptTransfer do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Records.Application.{DraftRepository, TransferRepository}
  alias OpenSbc.Records.Domain.{Draft, Transfer}

  @spec call(Viewer.t() | nil, term(), DateTime.t()) :: {:ok, String.t()} | {:error, :not_found}
  def call(%Viewer{id: user_id}, transfer_id, %DateTime{} = now) do
    with %Transfer{to_user_id: ^user_id} = transfer <- TransferRepository.impl().get(transfer_id),
         true <- Transfer.open?(transfer, now) do
      {token, draft} =
        Draft.new(
          user_id,
          transfer.sandbox_id,
          :transfer_accept,
          %{"transfer_id" => transfer.id},
          now
        )

      :ok = DraftRepository.impl().save(draft)
      {:ok, token}
    else
      _invalid -> {:error, :not_found}
    end
  end

  def call(nil, _transfer_id, _now), do: {:error, :not_found}
end
