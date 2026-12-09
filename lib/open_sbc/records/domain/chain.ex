defmodule OpenSbc.Records.Domain.Chain do
  @moduledoc false

  alias OpenSbc.Records.Domain.Entry

  @format_version 1

  @type draft :: %{
          sandbox_id: pos_integer(),
          sequence: pos_integer(),
          kind: Entry.kind(),
          title: String.t(),
          body: String.t() | nil,
          occurred_on: Date.t() | nil,
          corrects_sequence: pos_integer() | nil,
          signers: [Entry.signer()],
          recorded_at: DateTime.t(),
          previous_hash: String.t() | nil
        }

  @type problem :: {:broken_link | :hash_mismatch | :bad_signature | :sequence_gap, pos_integer()}

  @spec canonical(draft() | Entry.t()) :: String.t()
  def canonical(entry) do
    [
      {"body", entry.body},
      {"corrects", entry.corrects_sequence},
      {"kind", Atom.to_string(entry.kind)},
      {"occurred_on", entry.occurred_on && Date.to_iso8601(entry.occurred_on)},
      {"previous_hash", entry.previous_hash},
      {"recorded_at", DateTime.to_iso8601(entry.recorded_at)},
      {"sandbox_id", entry.sandbox_id},
      {"sequence", entry.sequence},
      {"signers", Enum.map(entry.signers, &"#{&1.user_id}:#{&1.username}")},
      {"title", entry.title},
      {"version", @format_version}
    ]
    |> Enum.map_join(",", fn {key, value} -> JSON.encode!(key) <> ":" <> JSON.encode!(value) end)
    |> then(&("{" <> &1 <> "}"))
  end

  @spec hash(draft() | Entry.t()) :: String.t()
  def hash(entry), do: :crypto.hash(:sha256, canonical(entry)) |> Base.encode16(case: :lower)

  @spec verify([Entry.t()], (String.t(), Entry.t() -> boolean())) :: :ok | {:error, problem()}
  def verify(entries, signature_valid?) do
    entries
    |> Enum.sort_by(& &1.sequence)
    |> Enum.reduce_while({nil, 0}, fn entry, {previous_hash, previous_sequence} ->
      cond do
        entry.sequence != previous_sequence + 1 ->
          {:halt, {:error, {:sequence_gap, entry.sequence}}}

        entry.previous_hash != previous_hash ->
          {:halt, {:error, {:broken_link, entry.sequence}}}

        hash(entry) != entry.hash ->
          {:halt, {:error, {:hash_mismatch, entry.sequence}}}

        not signature_valid?.(entry.hash, entry) ->
          {:halt, {:error, {:bad_signature, entry.sequence}}}

        true ->
          {:cont, {entry.hash, entry.sequence}}
      end
    end)
    |> case do
      {:error, problem} -> {:error, problem}
      {_hash, _sequence} -> :ok
    end
  end
end
