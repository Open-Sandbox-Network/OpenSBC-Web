defmodule OpenSbc.Technologies.Infrastructure.EctoUsageReader do
  @moduledoc false

  @behaviour OpenSbc.Technologies.Application.UsageReader

  import Ecto.Query

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo
  alias OpenSbc.Technologies.Domain.UsageRow

  alias OpenSbc.Technologies.Infrastructure.{
    AssignmentRecord,
    CategoryLabelRecord,
    CategoryRecord,
    TechnologyRecord
  }

  @impl true
  def published_usage do
    usage_query()
    |> Repo.all()
    |> Enum.map(&struct(UsageRow, &1))
  end

  @impl true
  def usage_around(technology_id) do
    users = sandboxes_using(technology_id)

    usage_query()
    |> where([assignment], assignment.sandbox_id in subquery(users))
    |> Repo.all()
    |> Enum.map(&struct(UsageRow, &1))
  end

  @impl true
  def labels_around(technology_id) do
    users = sandboxes_using(technology_id)

    Repo.all(
      from label in CategoryLabelRecord,
        where: label.sandbox_id in subquery(users),
        select: %{
          sandbox_id: label.sandbox_id,
          category_id: label.category_id,
          label: label.label
        }
    )
  end

  @impl true
  def published_sandbox_count do
    Repo.one(from sandbox in SandboxRecord, where: sandbox.published, select: count(sandbox.id))
  end

  @impl true
  def covered_sandbox_count do
    Repo.one(
      from assignment in AssignmentRecord,
        join: sandbox in SandboxRecord,
        on: sandbox.id == assignment.sandbox_id,
        where: sandbox.published,
        select: count(assignment.sandbox_id, :distinct)
    )
  end

  defp sandboxes_using(technology_id) do
    from assignment in AssignmentRecord,
      join: sandbox in SandboxRecord,
      on: sandbox.id == assignment.sandbox_id,
      where: assignment.technology_id == ^technology_id and sandbox.published,
      distinct: true,
      select: assignment.sandbox_id
  end

  defp usage_query do
    from assignment in AssignmentRecord,
      join: sandbox in SandboxRecord,
      on: sandbox.id == assignment.sandbox_id,
      join: technology in TechnologyRecord,
      on: technology.id == assignment.technology_id,
      left_join: category in CategoryRecord,
      on: category.id == assignment.category_id,
      left_join: technology_icon in MediaRecord,
      on: technology_icon.id == technology.icon_media_id,
      left_join: sandbox_icon in MediaRecord,
      on: sandbox_icon.id == sandbox.icon_media_id,
      where: sandbox.published,
      select: %{
        sandbox_id: assignment.sandbox_id,
        technology_id: assignment.technology_id,
        name: technology.name,
        slug: technology.slug,
        icon_file: coalesce(technology_icon.display_file, technology_icon.original_file),
        category_id: assignment.category_id,
        category_name: category.name,
        category_slug: category.slug,
        group_name: category.group_name,
        category_position: category.position,
        assigned_at: assignment.inserted_at,
        sandbox_name: sandbox.name,
        sandbox_slug: sandbox.slug,
        sandbox_icon_file: coalesce(sandbox_icon.display_file, sandbox_icon.original_file)
      }
  end
end
