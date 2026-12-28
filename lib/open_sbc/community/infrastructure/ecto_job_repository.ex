defmodule OpenSbc.Community.Infrastructure.EctoJobRepository do
  @moduledoc false

  @behaviour OpenSbc.Community.Application.JobRepository

  import Ecto.Query

  alias OpenSbc.Community.Infrastructure.JobRecord
  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo

  @editable_fields [
    :position_type,
    :custom_position,
    :title,
    :description,
    :requirements,
    :additional_info,
    :application_method,
    :compensation_type,
    :compensation_details,
    :ats_enabled,
    :deadline,
    :status,
    :closed_at
  ]

  @impl true
  def list_for_sandbox(sandbox_id, include_all, row_offset, row_limit) do
    job_query()
    |> where([job: j], j.sandbox_id == ^sandbox_id)
    |> open_only(include_all)
    |> newest_first()
    |> offset(^row_offset)
    |> limit(^row_limit)
    |> Repo.all()
  end

  @impl true
  def count_not_open(sandbox_id) do
    Repo.one(
      from j in JobRecord,
        where: j.sandbox_id == ^sandbox_id and j.status != "open",
        select: count()
    )
  end

  @impl true
  def board(position, today, row_offset, row_limit) do
    job_query()
    |> on_board(today)
    |> of_position(position)
    |> newest_first()
    |> offset(^row_offset)
    |> limit(^row_limit)
    |> Repo.all()
  end

  @impl true
  def board_position_counts(today) do
    from(j in JobRecord,
      as: :job,
      join: s in SandboxRecord,
      as: :sandbox,
      on: s.id == j.sandbox_id,
      group_by: j.position_type,
      select: {j.position_type, count()}
    )
    |> on_board(today)
    |> Repo.all()
    |> Map.new()
  end

  @impl true
  def fetch(id) do
    case job_query() |> where([job: j], j.id == ^id) |> Repo.one() do
      nil -> {:error, :not_found}
      job -> {:ok, job}
    end
  end

  @impl true
  def latest_created_at(sandbox_id, author_id) do
    Repo.one(
      from j in JobRecord,
        where: j.sandbox_id == ^sandbox_id and j.author_id == ^author_id,
        order_by: [desc: j.inserted_at, desc: j.id],
        limit: 1,
        select: j.inserted_at
    )
  end

  @impl true
  def insert(attributes) do
    record = Repo.insert!(struct(JobRecord, attributes))
    {:ok, record.id}
  end

  @impl true
  def update(id, attributes) do
    changes =
      attributes
      |> Map.take(@editable_fields)
      |> Map.put(:updated_at, DateTime.utc_now() |> DateTime.truncate(:second))
      |> Enum.to_list()

    case Repo.update_all(from(j in JobRecord, where: j.id == ^id), set: changes) do
      {1, _rows} -> :ok
      {_count, _rows} -> {:error, :not_found}
    end
  end

  @impl true
  def delete(id) do
    Repo.delete_all(from j in JobRecord, where: j.id == ^id)
    :ok
  end

  defp job_query do
    from j in JobRecord,
      as: :job,
      join: s in SandboxRecord,
      as: :sandbox,
      on: s.id == j.sandbox_id,
      left_join: icon in MediaRecord,
      on: icon.id == s.icon_media_id,
      select: %{
        id: j.id,
        sandbox_id: j.sandbox_id,
        author_id: j.author_id,
        position_type: j.position_type,
        custom_position: j.custom_position,
        title: j.title,
        description: j.description,
        requirements: j.requirements,
        additional_info: j.additional_info,
        application_method: j.application_method,
        compensation_type: j.compensation_type,
        compensation_details: j.compensation_details,
        status: j.status,
        ats_enabled: j.ats_enabled,
        deadline: j.deadline,
        closed_at: j.closed_at,
        inserted_at: j.inserted_at,
        updated_at: j.updated_at,
        sandbox_name: s.name,
        sandbox_slug: s.slug,
        sandbox_icon_file: coalesce(icon.display_file, icon.original_file)
      }
  end

  defp on_board(query, today) do
    where(
      query,
      [job: j, sandbox: s],
      s.published == true and j.status == "open" and
        (is_nil(j.deadline) or j.deadline >= ^today)
    )
  end

  defp open_only(query, true), do: query
  defp open_only(query, false), do: where(query, [job: j], j.status == "open")

  defp of_position(query, nil), do: query
  defp of_position(query, position), do: where(query, [job: j], j.position_type == ^position)

  defp newest_first(query), do: order_by(query, [job: j], desc: j.inserted_at, desc: j.id)
end
