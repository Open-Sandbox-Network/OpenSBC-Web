defmodule OpenSbc.Records.Application.ListOpenTransfers do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Records.Application.TransferRepository
  alias OpenSbc.Records.Domain.Transfer

  @spec incoming(Viewer.t() | nil, DateTime.t()) :: [Transfer.t()]
  def incoming(%Viewer{id: user_id}, %DateTime{} = now),
    do: TransferRepository.impl().incoming(user_id, now)

  def incoming(nil, _now), do: []

  @spec for_sandbox(pos_integer(), DateTime.t()) :: Transfer.t() | nil
  def for_sandbox(sandbox_id, %DateTime{} = now),
    do: TransferRepository.impl().open_for_sandbox(sandbox_id, now)
end
