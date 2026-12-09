defmodule OpenSbc.Technologies.Infrastructure.EctoStackRepository do
  @moduledoc false

  @behaviour OpenSbc.Technologies.Application.StackRepository

  import Ecto.Query

  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo
  alias OpenSbc.Technologies.Domain.{StackEntry, Technology}

  alias OpenSbc.Technologies.Infrastructure.{
    AssignmentRecord,
    CategoryLabelRecord,
    CategoryRecord,
    EctoTechnologyCatalogue,
    TechnologyRecord
  }

  @impl true
  def entries(sandbox_id) do
    Repo.all(
      from assignment in AssignmentRecord,
        join: technology in TechnologyRecord,
        on: technology.id == assignment.technology_id,
        left_join: category in CategoryRecord,
        on: category.id == assignment.category_id,
        left_join: icon in MediaRecord,
        on: icon.id == technology.icon_media_id,
        where: assignment.sandbox_id == ^sandbox_id,
        select:
          {assignment, technology, category, coalesce(icon.display_file, icon.original_file)}
    )
    |> Enum.map(&to_entry/1)
    |> Enum.sort_by(&StackEntry.sort_key/1)
  end

  @impl true
  def labels(sandbox_id) do
    Repo.all(
      from label in CategoryLabelRecord,
        join: category in CategoryRecord,
        on: category.id == label.category_id,
        where: label.sandbox_id == ^sandbox_id,
        select: {category, label.label}
    )
    |> Enum.map(fn {category, label} ->
      {EctoTechnologyCatalogue.to_category(category), label}
    end)
  end

  @impl true
  def listed?(sandbox_id, technology_id) do
    Repo.exists?(
      from assignment in AssignmentRecord,
        where: assignment.sandbox_id == ^sandbox_id and assignment.technology_id == ^technology_id
    )
  end

  @impl true
  def attach(sandbox_id, technology_id, category_id, actor_id) do
    row = %{
      sandbox_id: sandbox_id,
      technology_id: technology_id,
      category_id: category_id,
      assigned_by_id: actor_id,
      inserted_at: now()
    }

    case Repo.insert_all(AssignmentRecord, [row], on_conflict: :nothing) do
      {0, _rows} -> :already_listed
      {_count, _rows} -> :attached
    end
  end

  @impl true
  def detach(sandbox_id, assignment_id) do
    scope =
      from assignment in AssignmentRecord,
        where: assignment.id == ^assignment_id and assignment.sandbox_id == ^sandbox_id

    found =
      Repo.one(
        from assignment in scope,
          join: technology in TechnologyRecord,
          on: technology.id == assignment.technology_id,
          left_join: category in CategoryRecord,
          on: category.id == assignment.category_id,
          select: %{
            technology_id: technology.id,
            technology_name: technology.name,
            category_name: category.name
          }
      )

    case found do
      nil ->
        {:error, :not_found}

      removed ->
        Repo.delete_all(scope)
        {:ok, removed}
    end
  end

  @impl true
  def put_label(sandbox_id, category_id, nil) do
    Repo.delete_all(
      from label in CategoryLabelRecord,
        where: label.sandbox_id == ^sandbox_id and label.category_id == ^category_id
    )

    :ok
  end

  def put_label(sandbox_id, category_id, label) do
    Repo.insert_all(
      CategoryLabelRecord,
      [%{sandbox_id: sandbox_id, category_id: category_id, label: label, inserted_at: now()}],
      on_conflict: {:replace, [:label]},
      conflict_target: [:sandbox_id, :category_id]
    )

    :ok
  end

  @impl true
  def import_entries(sandbox_id, entries, actor_id, create_missing) do
    Repo.transact(fn ->
      result =
        Enum.reduce(
          entries,
          %{attached: 0, already_listed: 0, created: 0, skipped: []},
          &import_entry(&1, &2, sandbox_id, actor_id, create_missing)
        )

      {:ok, %{result | skipped: result.skipped |> Enum.reverse() |> Enum.uniq()}}
    end)
  end

  defp import_entry(entry, result, sandbox_id, actor_id, create_missing) do
    case resolve_technology(entry, actor_id, create_missing) do
      {:ok, technology_id, created?} ->
        link_default_category(technology_id, entry.category_id)
        outcome = attach(sandbox_id, technology_id, entry.category_id, actor_id)
        created_count = if created?, do: 1, else: 0

        result
        |> Map.update!(outcome, &(&1 + 1))
        |> Map.update!(:created, &(&1 + created_count))

      :skipped ->
        %{result | skipped: [entry.name | result.skipped]}
    end
  end

  defp resolve_technology(entry, actor_id, create_missing) do
    existing =
      Repo.one(
        from technology in TechnologyRecord,
          where: technology.slug == ^entry.slug,
          select: technology.id
      )

    case existing do
      nil when create_missing ->
        created =
          Repo.insert!(%TechnologyRecord{
            name: entry.name,
            slug: entry.slug,
            created_by_id: actor_id
          })

        {:ok, created.id, true}

      nil ->
        :skipped

      technology_id ->
        {:ok, technology_id, false}
    end
  end

  defp link_default_category(technology_id, category_id) do
    Repo.insert_all(
      "technology_category_links",
      [%{technology_id: technology_id, category_id: category_id}],
      on_conflict: :nothing
    )
  end

  defp to_entry({assignment, technology, category, icon_file}) do
    %StackEntry{
      id: assignment.id,
      technology: %Technology{
        id: technology.id,
        name: technology.name,
        slug: technology.slug,
        icon_file: icon_file
      },
      category: category && EctoTechnologyCatalogue.to_category(category),
      assigned_at: assignment.inserted_at
    }
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
