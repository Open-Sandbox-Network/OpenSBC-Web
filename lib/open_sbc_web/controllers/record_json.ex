defmodule OpenSbcWeb.RecordJSON do
  @moduledoc false

  alias OpenSbc.Records.Domain.{Chain, Entry}

  @spec key(map()) :: map()
  def key(key) do
    %{
      key_id: key.key_id,
      algorithm: key.algorithm,
      public_key: key.public_key,
      signs: "the lowercase hex sha256 hash of each entry's canonical payload, as UTF-8 text"
    }
  end

  @spec chain(map()) :: map()
  def chain(export) do
    %{
      sandbox: %{id: export.sandbox.id, slug: export.sandbox.slug, name: export.sandbox.name},
      key: key(export.key),
      verified: export.verification == :ok,
      problem: problem(export.verification),
      entries: Enum.map(export.entries, &entry/1)
    }
  end

  defp entry(%Entry{} = entry) do
    %{
      id: entry.id,
      sequence: entry.sequence,
      kind: Atom.to_string(entry.kind),
      title: entry.title,
      body: entry.body,
      occurred_on: entry.occurred_on && Date.to_iso8601(entry.occurred_on),
      corrects: entry.corrects_sequence,
      signers: Enum.map(entry.signers, &%{user_id: &1.user_id, username: &1.username}),
      recorded_at: DateTime.to_iso8601(entry.recorded_at),
      previous_hash: entry.previous_hash,
      hash: entry.hash,
      signature: entry.signature,
      key_id: entry.key_id,
      canonical: Chain.canonical(entry)
    }
  end

  defp problem(:ok), do: nil

  defp problem({:error, {reason, sequence}}),
    do: %{reason: Atom.to_string(reason), sequence: sequence}
end
