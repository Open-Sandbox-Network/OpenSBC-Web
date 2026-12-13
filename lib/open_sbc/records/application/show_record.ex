defmodule OpenSbc.Records.Application.ShowRecord do
  @moduledoc false

  alias OpenSbc.Records.Application.{RecordRepository, RecordSigner, SnapshotRepository}
  alias OpenSbc.Records.Domain.{Chain, Entry}

  @spec call(String.t()) ::
          {:ok,
           %{
             entry: Entry.t(),
             snapshot: map() | nil,
             signature_valid: boolean(),
             hash_valid: boolean()
           }}
          | {:error, :not_found}
  def call(id) when is_binary(id) do
    with {id, ""} when id > 0 <- Integer.parse(id),
         %Entry{} = entry <- RecordRepository.impl().get(id) do
      {:ok,
       %{
         entry: entry,
         snapshot:
           if(entry.kind in [:shutdown, :deleted], do: SnapshotRepository.impl().get(entry.id)),
         hash_valid: Chain.hash(entry) == entry.hash,
         signature_valid: RecordSigner.impl().valid?(entry.hash, entry.signature, entry.key_id)
       }}
    else
      _missing -> {:error, :not_found}
    end
  end
end
