defmodule OpenSbc.Records.Infrastructure.EctoRecordRepository do
  @moduledoc false

  @behaviour OpenSbc.Records.Application.RecordRepository

  import Ecto.Query

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Records.Domain.Entry
  alias OpenSbc.Records.Infrastructure.RecordEntryRecord
  alias OpenSbc.Repo

  @kinds Map.new(Entry.kinds(), &{Atom.to_string(&1), &1})

  @impl true
  def append(sandbox_id, build) do
    Repo.transaction(fn ->
      with %SandboxRecord{} = sandbox <- Repo.get(SandboxRecord, sandbox_id) do
        entry =
          build.(%{id: sandbox.id, slug: sandbox.slug, name: sandbox.name}, head(sandbox_id))

        record = Repo.insert!(to_record(entry))
        %{entry | id: record.id}
      else
        nil -> Repo.rollback(:not_found)
      end
    end)
  end

  @impl true
  def list(filters) do
    visible()
    |> filter_kind(filters[:kind])
    |> filter_sandbox(filters[:sandbox_id])
    |> order_by([entry: e], desc: e.recorded_at, desc: e.id)
    |> limit(^filters.limit)
    |> offset(^filters.offset)
    |> Repo.all()
    |> Enum.map(&to_entry/1)
  end

  @impl true
  def get(id) do
    visible()
    |> where([entry: e], e.id == ^id)
    |> Repo.one()
    |> then(&(&1 && to_entry(&1)))
  end

  @impl true
  def chain(sandbox_id) do
    from(e in RecordEntryRecord, where: e.chain_sandbox_id == ^sandbox_id, order_by: e.sequence)
    |> Repo.all()
    |> Enum.map(&to_entry/1)
  end

  @impl true
  def head(sandbox_id) do
    from(e in RecordEntryRecord,
      where: e.chain_sandbox_id == ^sandbox_id,
      order_by: [desc: e.sequence],
      limit: 1,
      select: %{sequence: e.sequence, hash: e.hash}
    )
    |> Repo.one()
  end

  @impl true
  def sandbox_by_slug(slug) do
    from(s in SandboxRecord,
      where: s.slug == ^slug and s.published,
      select: %{id: s.id, slug: s.slug, name: s.name}
    )
    |> Repo.one()
  end

  @impl true
  def chain_by_slug(slug) do
    case sandbox_by_slug(slug) do
      nil -> deleted_chain_by_slug(slug)
      sandbox -> Map.put(sandbox, :deleted, false)
    end
  end

  defp deleted_chain_by_slug(slug) do
    if Repo.exists?(from s in SandboxRecord, where: s.slug == ^slug) do
      nil
    else
      from(e in RecordEntryRecord,
        where: is_nil(e.sandbox_id) and e.sandbox_slug == ^slug,
        order_by: [desc: e.chain_sandbox_id, desc: e.sequence],
        limit: 1,
        select: %{
          id: e.chain_sandbox_id,
          slug: e.sandbox_slug,
          name: e.sandbox_name,
          deleted: true
        }
      )
      |> Repo.one()
    end
  end

  defp visible do
    from e in RecordEntryRecord,
      as: :entry,
      left_join: s in SandboxRecord,
      on: s.id == e.sandbox_id,
      where: is_nil(e.sandbox_id) or s.published
  end

  defp filter_kind(query, nil), do: query

  defp filter_kind(query, kind),
    do: where(query, [entry: e], e.kind == ^Atom.to_string(kind))

  defp filter_sandbox(query, nil), do: query

  defp filter_sandbox(query, sandbox_id),
    do: where(query, [entry: e], e.chain_sandbox_id == ^sandbox_id)

  defp to_record(%Entry{} = entry) do
    %RecordEntryRecord{
      sandbox_id: entry.sandbox_id,
      chain_sandbox_id: entry.sandbox_id,
      sandbox_slug: entry.sandbox_slug,
      sandbox_name: entry.sandbox_name,
      sequence: entry.sequence,
      kind: Atom.to_string(entry.kind),
      title: entry.title,
      body: entry.body,
      occurred_on: entry.occurred_on,
      corrects_sequence: entry.corrects_sequence,
      signers: JSON.encode!(Enum.map(entry.signers, &[&1.user_id, &1.username])),
      recorded_at: entry.recorded_at,
      previous_hash: entry.previous_hash,
      hash: entry.hash,
      signature: entry.signature,
      key_id: entry.key_id
    }
  end

  defp to_entry(%RecordEntryRecord{} = record) do
    %Entry{
      id: record.id,
      sandbox_id: record.chain_sandbox_id,
      sandbox_slug: record.sandbox_slug,
      sandbox_name: record.sandbox_name,
      sequence: record.sequence,
      kind: Map.fetch!(@kinds, record.kind),
      title: record.title,
      body: record.body,
      occurred_on: record.occurred_on,
      corrects_sequence: record.corrects_sequence,
      signers:
        record.signers
        |> JSON.decode!()
        |> Enum.map(fn [user_id, username] -> %{user_id: user_id, username: username} end),
      recorded_at: record.recorded_at,
      previous_hash: record.previous_hash,
      hash: record.hash,
      signature: record.signature,
      key_id: record.key_id
    }
  end
end
