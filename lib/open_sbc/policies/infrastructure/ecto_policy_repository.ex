defmodule OpenSbc.Policies.Infrastructure.EctoPolicyRepository do
  @moduledoc false

  @behaviour OpenSbc.Policies.Application.PolicyRepository

  import Ecto.Query

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Policies.Domain.{PolicySource, PolicyVersion}
  alias OpenSbc.Policies.Infrastructure.{PolicySourceRecord, PolicyVersionRecord}
  alias OpenSbc.Repo

  @kinds %{"terms" => :terms, "privacy" => :privacy}
  @statuses %{"pending" => :pending, "found" => :found, "not_found" => :not_found}

  @impl true
  def sites_to_scan do
    from(s in SandboxRecord,
      where:
        s.published and is_nil(s.shut_down_on) and not is_nil(s.website_url) and
          s.website_url != "",
      order_by: s.id,
      select: %{sandbox_id: s.id, slug: s.slug, website_url: s.website_url}
    )
    |> Repo.all()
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
  def sources(sandbox_id) do
    from(p in PolicySourceRecord, where: p.sandbox_id == ^sandbox_id)
    |> Repo.all()
    |> Enum.map(&to_source/1)
  end

  @impl true
  def source(sandbox_id, kind) do
    from(p in PolicySourceRecord,
      where: p.sandbox_id == ^sandbox_id and p.kind == ^Atom.to_string(kind)
    )
    |> Repo.one()
    |> then(&(&1 && to_source(&1)))
  end

  @impl true
  def save_source(%PolicySource{} = source) do
    record = %PolicySourceRecord{
      id: source.id,
      sandbox_id: source.sandbox_id,
      kind: Atom.to_string(source.kind),
      url: source.url,
      manual: source.manual,
      status: Atom.to_string(source.status),
      last_checked_at: truncate(source.last_checked_at),
      last_changed_at: truncate(source.last_changed_at)
    }

    record
    |> Repo.insert!(
      on_conflict: {:replace, [:url, :manual, :status, :last_checked_at, :last_changed_at]},
      conflict_target: [:sandbox_id, :kind],
      returning: true
    )
    |> to_source()
  end

  @impl true
  def latest_version(source_id) do
    from(v in PolicyVersionRecord,
      where: v.source_id == ^source_id,
      order_by: [desc: v.captured_at, desc: v.id],
      limit: 1
    )
    |> Repo.one()
    |> then(&(&1 && to_version(&1)))
  end

  @impl true
  def add_version(%PolicyVersion{} = version) do
    record =
      Repo.insert!(%PolicyVersionRecord{
        source_id: version.source_id,
        sandbox_id: version.sandbox_id,
        kind: Atom.to_string(version.kind),
        url: version.url,
        text: version.text,
        digest: version.digest,
        captured_at: version.captured_at
      })

    %{version | id: record.id}
  end

  @impl true
  def versions(source_id) do
    from(v in PolicyVersionRecord,
      where: v.source_id == ^source_id,
      order_by: [desc: v.captured_at, desc: v.id],
      select: %{id: v.id, digest: v.digest, url: v.url, captured_at: v.captured_at}
    )
    |> Repo.all()
  end

  @impl true
  def version(id) when is_integer(id) do
    case Repo.get(PolicyVersionRecord, id) do
      nil -> nil
      record -> to_version(record)
    end
  end

  defp truncate(nil), do: nil
  defp truncate(%DateTime{} = at), do: DateTime.truncate(at, :second)

  defp to_source(%PolicySourceRecord{} = record) do
    %PolicySource{
      id: record.id,
      sandbox_id: record.sandbox_id,
      kind: Map.fetch!(@kinds, record.kind),
      url: record.url,
      manual: record.manual,
      status: Map.get(@statuses, record.status, :pending),
      last_checked_at: record.last_checked_at,
      last_changed_at: record.last_changed_at
    }
  end

  defp to_version(%PolicyVersionRecord{} = record) do
    %PolicyVersion{
      id: record.id,
      source_id: record.source_id,
      sandbox_id: record.sandbox_id,
      kind: Map.fetch!(@kinds, record.kind),
      url: record.url,
      text: record.text,
      digest: record.digest,
      captured_at: record.captured_at
    }
  end
end
