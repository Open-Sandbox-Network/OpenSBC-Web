defmodule OpenSbc.Community.Infrastructure.EctoSitemapReader do
  @moduledoc false

  @behaviour OpenSbc.Community.Application.SitemapReader

  import Ecto.Query

  alias OpenSbc.Community.Infrastructure.JobRecord
  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Repo
  alias OpenSbc.Technologies.Infrastructure.TechnologyRecord

  @tabs [:reviews, :updates, :jobs, :technologies, :suggestions]

  @impl true
  def published_sandboxes(row_limit) do
    Repo.all(
      from s in SandboxRecord,
        where: s.published == true,
        order_by: [asc: s.id],
        limit: ^row_limit,
        select: %{
          slug: s.slug,
          updated_at: s.updated_at,
          reviews: fragment("EXISTS (SELECT 1 FROM reviews r WHERE r.sandbox_id = ?)", s.id),
          updates:
            fragment(
              "EXISTS (SELECT 1 FROM sandbox_updates u WHERE u.sandbox_id = ? AND u.status = 'published')",
              s.id
            ),
          jobs:
            fragment(
              "EXISTS (SELECT 1 FROM sandbox_jobs j WHERE j.sandbox_id = ? AND j.status = 'open')",
              s.id
            ),
          technologies:
            fragment("EXISTS (SELECT 1 FROM sandbox_technologies t WHERE t.sandbox_id = ?)", s.id),
          suggestions:
            fragment(
              "EXISTS (SELECT 1 FROM sandbox_suggestions g WHERE g.sandbox_id = ? AND g.status = 'pending')",
              s.id
            )
        }
    )
    |> Enum.map(fn row ->
      %{
        slug: row.slug,
        updated_at: row.updated_at,
        tabs: Enum.filter(@tabs, &(Map.fetch!(row, &1) == 1))
      }
    end)
  end

  @impl true
  def used_technologies(row_limit) do
    Repo.all(
      from t in TechnologyRecord,
        where:
          fragment(
            "EXISTS (SELECT 1 FROM sandbox_technologies st JOIN sandboxes s ON s.id = st.sandbox_id WHERE st.technology_id = ? AND s.published = 1)",
            t.id
          ),
        order_by: [asc: t.slug],
        limit: ^row_limit,
        select: %{slug: t.slug, updated_at: t.updated_at}
    )
  end

  @impl true
  def open_jobs(today, row_limit) do
    Repo.all(
      from j in JobRecord,
        join: s in SandboxRecord,
        on: s.id == j.sandbox_id,
        where:
          s.published == true and j.status == "open" and
            (is_nil(j.deadline) or j.deadline >= ^today),
        order_by: [desc: j.inserted_at],
        limit: ^row_limit,
        select: %{id: j.id, updated_at: j.updated_at}
    )
  end
end
