defmodule OpenSbc.Technologies.Infrastructure.Admin.EctoAdminTechnologyRepository do
  @moduledoc false

  @behaviour OpenSbc.Technologies.Application.Admin.AdminTechnologyRepository

  import Ecto.Query
  import OpenSbc.Directory.Infrastructure.Admin.TextMatch

  require OpenSbc.Search.Infrastructure.FullText

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Search.Infrastructure.FullText
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo

  alias OpenSbc.Technologies.Infrastructure.{
    AssignmentRecord,
    CategoryRecord,
    TechnologyRecord
  }

  @links "technology_category_links"

  @impl true
  def categories do
    Repo.all(
      from c in CategoryRecord,
        order_by: [asc: c.position, asc: c.name],
        select: %{
          id: c.id,
          name: c.name,
          slug: c.slug,
          group_name: c.group_name,
          position: c.position
        }
    )
  end

  @impl true
  def list(query) do
    usage =
      from a in AssignmentRecord,
        join: s in SandboxRecord,
        on: s.id == a.sandbox_id,
        where: s.published,
        group_by: a.technology_id,
        select: %{technology_id: a.technology_id, count: count(a.sandbox_id, :distinct)}

    rows =
      from(t in TechnologyRecord,
        left_join: m in MediaRecord,
        on: m.id == t.icon_media_id,
        left_join: u in subquery(usage),
        on: u.technology_id == t.id,
        order_by: [asc: t.name, asc: t.id],
        select: %{
          id: t.id,
          name: t.name,
          slug: t.slug,
          icon_file: coalesce(m.display_file, m.original_file),
          usage: coalesce(u.count, 0)
        }
      )
      |> filter_query(query)
      |> Repo.all()

    names = category_names(Enum.map(rows, & &1.id))
    Enum.map(rows, &Map.put(&1, :categories, Map.get(names, &1.id, [])))
  end

  @impl true
  def fetch(id) do
    query =
      from t in TechnologyRecord,
        left_join: m in MediaRecord,
        on: m.id == t.icon_media_id,
        where: t.id == ^id,
        select: %{
          id: t.id,
          name: t.name,
          slug: t.slug,
          icon_file: coalesce(m.display_file, m.original_file)
        }

    case Repo.one(query) do
      nil ->
        {:error, :not_found}

      technology ->
        category_ids =
          Repo.all(
            from t in TechnologyRecord,
              join: c in assoc(t, :categories),
              where: t.id == ^id,
              select: c.id
          )

        assignments =
          Repo.one(
            from a in AssignmentRecord,
              where: a.technology_id == ^id,
              select: count(a.sandbox_id, :distinct)
          )

        {:ok, Map.merge(technology, %{category_ids: category_ids, assignments: assignments})}
    end
  end

  @impl true
  def slug_owner(slug) do
    Repo.one(from t in TechnologyRecord, where: t.slug == ^slug, select: t.id)
  end

  @impl true
  def create(attrs, actor_id) do
    Repo.transact(
      fn ->
        technology =
          Repo.insert!(%TechnologyRecord{
            name: attrs.name,
            slug: attrs.slug,
            icon_media_id: Map.get(attrs, :icon_media_id),
            created_by_id: actor_id
          })

        :ok = replace_categories(technology.id, attrs.category_ids)
        {:ok, technology.id}
      end,
      mode: :immediate
    )
  end

  @impl true
  def update(id, attrs) do
    result =
      Repo.transact(
        fn ->
          case Repo.get(TechnologyRecord, id) do
            nil ->
              {:error, :not_found}

            record ->
              record
              |> Ecto.Changeset.change(Map.take(attrs, [:name, :slug, :icon_media_id]))
              |> Repo.update!()

              :ok = replace_categories(id, attrs.category_ids)
              {:ok, id}
          end
        end,
        mode: :immediate
      )

    case result do
      {:ok, _id} -> :ok
      error -> error
    end
  end

  @impl true
  def delete(id) do
    case Repo.get(TechnologyRecord, id) do
      nil ->
        {:error, :not_found}

      record ->
        Repo.delete!(record)
        {:ok, record.name}
    end
  end

  defp filter_query(query, ""), do: query

  defp filter_query(query, term) do
    case FullText.phrase(term) do
      {:indexed, phrase} ->
        where(query, [t], FullText.indexed(t.id, "technology_search", ^phrase))

      {:scan, needle} ->
        where(query, [t], contains_text(t.name, ^needle) or contains_text(t.slug, ^needle))
    end
  end

  defp category_names([]), do: %{}

  defp category_names(technology_ids) do
    from(t in TechnologyRecord,
      join: c in assoc(t, :categories),
      where: t.id in ^technology_ids,
      order_by: [asc: c.position, asc: c.name],
      select: {t.id, c.name}
    )
    |> Repo.all()
    |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
  end

  defp replace_categories(technology_id, category_ids) do
    Repo.delete_all(from l in @links, where: l.technology_id == ^technology_id)
    insert_links(technology_id, category_ids)
  end

  defp insert_links(_technology_id, []), do: :ok

  defp insert_links(technology_id, category_ids) do
    Repo.insert_all(
      @links,
      Enum.map(category_ids, &%{technology_id: technology_id, category_id: &1})
    )

    :ok
  end
end
