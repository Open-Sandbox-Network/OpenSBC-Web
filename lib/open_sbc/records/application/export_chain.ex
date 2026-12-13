defmodule OpenSbc.Records.Application.ExportChain do
  @moduledoc false

  alias OpenSbc.Records.Application.{RecordRepository, RecordSigner}
  alias OpenSbc.Records.Domain.{Chain, Entry}

  @type export :: %{
          sandbox: RecordRepository.chain_sandbox(),
          entries: [Entry.t()],
          verification: :ok | {:error, Chain.problem()},
          key: RecordSigner.public_key()
        }

  @spec call(String.t()) :: {:ok, export()} | {:error, :not_found}
  def call(slug) when is_binary(slug) do
    repository = RecordRepository.impl()
    signer = RecordSigner.impl()

    case repository.chain_by_slug(slug) do
      nil ->
        {:error, :not_found}

      sandbox ->
        entries = repository.chain(sandbox.id)

        {:ok,
         %{
           sandbox: sandbox,
           entries: entries,
           verification:
             Chain.verify(entries, fn hash, entry ->
               signer.valid?(hash, entry.signature, entry.key_id)
             end),
           key: signer.public_key()
         }}
    end
  end
end
