defmodule OpenSbc.Directory.Infrastructure.EctoDirectoryReader do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.DirectoryReader

  import Ecto.Query

  require OpenSbc.Search.Infrastructure.FullText

  alias OpenSbc.Directory.Domain.DirectoryQuery
  alias OpenSbc.Search.Infrastructure.FullText
  alias OpenSbc.Directory.Infrastructure.{DirectoryEntryQuery, SandboxRecord}
  alias OpenSbc.Repo
  alias OpenSbc.Technologies.Infrastructure.{AssignmentRecord, TechnologyRecord}

  @impl true
  def search(%DirectoryQuery{} = query, row_limit) do
    DirectoryEntryQuery.published()
    |> filter(query)
    |> sort(query.sort)
    |> DirectoryEntryQuery.entries(row_limit)
  end

  @impl true
  def count(%DirectoryQuery{} = query) do
    from(s in SandboxRecord, as: :sandbox, where: s.published)
    |> filter(query)
    |> select([sandbox: s], count(s.id))
    |> Repo.one()
  end

  @impl true
  def technology_options(row_limit, selected) do
    leading = Repo.all(technology_usage() |> limit(^row_limit))
    missing = selected -- Enum.map(leading, & &1.slug)

    extra =
      case missing do
        [] -> []
        slugs -> Repo.all(where(technology_usage(), [technology: t], t.slug in ^slugs))
      end

    Enum.sort_by(leading ++ extra, &String.downcase(&1.name))
  end

  defp technology_usage do
    from a in AssignmentRecord,
      join: t in TechnologyRecord,
      as: :technology,
      on: t.id == a.technology_id,
      join: s in SandboxRecord,
      on: s.id == a.sandbox_id,
      where: s.published,
      group_by: [t.id, t.slug, t.name],
      order_by: [desc: count(a.sandbox_id, :distinct), asc: t.name],
      select: %{slug: t.slug, name: t.name, count: count(a.sandbox_id, :distinct)}
  end

  defp filter(base, %DirectoryQuery{} = query) do
    base
    |> filter_text(query.text)
    |> filter_dimension(query.dimension)
    |> filter_status(query.status)
    |> filter_platform(query.platform)
    |> filter_access(query.access)
    |> filter_technologies(query.technologies)
  end

  defp filter_text(base, ""), do: base

  defp filter_text(base, text) do
    case FullText.phrase(text, ~w(name description tags)) do
      {:indexed, phrase} ->
        where(base, [sandbox: s], FullText.indexed(s.id, "sandbox_search", ^phrase))

      {:scan, needle} ->
        where(
          base,
          [sandbox: s],
          fragment(
            "instr(lower(coalesce(?, '') || ' ' || coalesce(?, '') || ' ' || coalesce(?, '')), ?) > 0",
            s.name,
            s.description,
            s.tags,
            ^needle
          )
        )
    end
  end

  defp filter_dimension(base, nil), do: base

  defp filter_dimension(base, key) do
    dimension = DirectoryQuery.stored_dimension(key)
    where(base, [sandbox: s], s.dimension == ^dimension)
  end

  defp filter_status(base, "shut-down"),
    do: where(base, [sandbox: s], not is_nil(s.shut_down_on))

  defp filter_status(base, status) do
    base
    |> where([sandbox: s], is_nil(s.shut_down_on))
    |> filter_website_status(status)
  end

  defp filter_website_status(base, nil), do: base

  defp filter_website_status(base, "offline") do
    where(base, [sandbox: s], fragment("instr(lower(?), 'offline') > 0", s.website_status))
  end

  defp filter_website_status(base, "online") do
    where(
      base,
      [sandbox: s],
      fragment(
        "instr(lower(?), 'offline') = 0 AND instr(lower(?), 'online') > 0",
        s.website_status,
        s.website_status
      )
    )
  end

  defp filter_website_status(base, "development") do
    where(
      base,
      [sandbox: s],
      fragment(
        "instr(lower(?), 'offline') = 0 AND instr(lower(?), 'online') = 0",
        s.website_status,
        s.website_status
      )
    )
  end

  defp filter_platform(base, nil), do: base

  defp filter_platform(base, "macos") do
    where(
      base,
      [sandbox: s],
      fragment(
        "(instr(lower(?), 'macos') > 0 OR instr(lower(?), 'mac os') > 0)",
        s.client_status,
        s.client_status
      )
    )
  end

  defp filter_platform(base, platform) do
    where(base, [sandbox: s], fragment("instr(lower(?), ?) > 0", s.client_status, ^platform))
  end

  defp filter_access(base, nil), do: base

  defp filter_access(base, key) do
    stage = DirectoryQuery.stored_access_stage(key)
    where(base, [sandbox: s], s.access_stage == ^stage)
  end

  defp filter_technologies(base, []), do: base

  defp filter_technologies(base, slugs) do
    required = length(slugs)

    matching =
      from a in AssignmentRecord,
        join: t in TechnologyRecord,
        on: t.id == a.technology_id,
        where: t.slug in ^slugs,
        group_by: a.sandbox_id,
        having: count(t.id, :distinct) == ^required,
        select: a.sandbox_id

    where(base, [sandbox: s], s.id in subquery(matching))
  end

  defp sort(base, "rating"), do: DirectoryEntryQuery.order_by_rating(base)
  defp sort(base, "name"), do: order_by(base, [sandbox: s], asc: s.name, asc: s.id)
  defp sort(base, "newest"), do: order_by(base, [sandbox: s], desc: s.inserted_at, desc: s.id)
  defp sort(base, _reviews), do: DirectoryEntryQuery.order_by_reviews(base)
end
