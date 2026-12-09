defmodule OpenSbc.Records.Application.CloseTransfer do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Records.Application.TransferRepository
  alias OpenSbc.Records.Domain.Transfer

  @spec call(Viewer.t() | nil, term(), DateTime.t()) ::
          {:ok, :declined | :cancelled, Transfer.t()} | {:error, :not_found}
  def call(%Viewer{id: user_id}, transfer_id, %DateTime{} = now) do
    repository = TransferRepository.impl()

    with %Transfer{} = transfer <- repository.get(transfer_id),
         true <- Transfer.open?(transfer, now),
         {:ok, status} <- closing_status(transfer, user_id) do
      :ok = repository.resolve(transfer.id, status, now)
      {:ok, status, transfer}
    else
      _invalid -> {:error, :not_found}
    end
  end

  def call(nil, _transfer_id, _now), do: {:error, :not_found}

  defp closing_status(%Transfer{to_user_id: user_id}, user_id), do: {:ok, :declined}
  defp closing_status(%Transfer{from_user_id: user_id}, user_id), do: {:ok, :cancelled}
  defp closing_status(_transfer, _user_id), do: :error
end
