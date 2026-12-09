defmodule OpenSbc.Records.Application.AppendEntry do
  @moduledoc false

  alias OpenSbc.Records.Application.{RecordRepository, RecordSigner}
  alias OpenSbc.Records.Domain.{Chain, Entry}

  @type content :: %{
          kind: Entry.kind(),
          title: String.t(),
          body: String.t() | nil,
          occurred_on: Date.t() | nil,
          corrects_sequence: pos_integer() | nil,
          signers: [Entry.signer()]
        }

  @spec call(pos_integer(), content(), DateTime.t()) :: {:ok, Entry.t()} | {:error, :not_found}
  def call(sandbox_id, content, %DateTime{} = now) do
    RecordRepository.impl().append(sandbox_id, fn sandbox, head ->
      draft = %{
        sandbox_id: sandbox.id,
        sequence: if(head, do: head.sequence + 1, else: 1),
        kind: content.kind,
        title: content.title,
        body: content.body,
        occurred_on: content.occurred_on,
        corrects_sequence: content.corrects_sequence,
        signers: content.signers,
        recorded_at: DateTime.truncate(now, :second),
        previous_hash: head && head.hash
      }

      hash = Chain.hash(draft)
      signed = RecordSigner.impl().sign(hash)

      struct!(
        Entry,
        Map.merge(draft, %{
          sandbox_slug: sandbox.slug,
          sandbox_name: sandbox.name,
          hash: hash,
          signature: signed.signature,
          key_id: signed.key_id
        })
      )
    end)
  end
end
