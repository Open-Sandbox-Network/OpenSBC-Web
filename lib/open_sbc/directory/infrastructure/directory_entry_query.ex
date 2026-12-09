defmodule OpenSbc.Directory.Infrastructure.DirectoryEntryQuery do
  @moduledoc false

  import Ecto.Query

  alias OpenSbc.Directory.Domain.DirectoryEntry
  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Monitoring.Infrastructure.SiteMonitorRecord
  alias OpenSbc.Reviews.Infrastructure.ReviewRecord
  alias OpenSbc.Verification.Infrastructure.VerificationRecord

  @description_length 280

  @spec published() :: Ecto.Query.t()
  def published do
    from s in SandboxRecord,
      as: :sandbox,
      where: s.published,
      left_join: stats in subquery(rating_stats()),
      as: :stats,
      on: stats.sandbox_id == s.id,
      left_join: icon in MediaRecord,
      as: :icon,
      on: icon.id == s.icon_media_id,
      left_join: verification in VerificationRecord,
      as: :verification,
      on: verification.sandbox_id == s.id and verification.status == "verified",
      left_join: monitor in SiteMonitorRecord,
      as: :monitor,
      on: monitor.sandbox_id == s.id and monitor.url == s.website_url
  end

  @spec operating(Ecto.Query.t()) :: Ecto.Query.t()
  def operating(query), do: where(query, [sandbox: s], is_nil(s.shut_down_on))

  @spec entries(Ecto.Query.t(), pos_integer()) :: [DirectoryEntry.t()]
  def entries(query, row_limit) do
    query
    |> limit(^row_limit)
    |> select(
      [sandbox: s, stats: stats, icon: icon, verification: verification, monitor: monitor],
      %{
        id: s.id,
        slug: s.slug,
        name: s.name,
        description: fragment("substr(?, 1, ?)", s.description, ^@description_length),
        icon_file: coalesce(icon.display_file, icon.original_file),
        average_rating: stats.average,
        rating_count: coalesce(stats.rating_count, 0),
        review_count: coalesce(stats.review_count, 0),
        access_stage: s.access_stage,
        dimension: s.dimension,
        notice: s.notice,
        website_url: s.website_url,
        verification_domain: verification.domain,
        site_state: monitor.state
      }
    )
    |> OpenSbc.Repo.all()
    |> Enum.map(&to_entry/1)
  end

  @spec order_by_reviews(Ecto.Query.t()) :: Ecto.Query.t()
  def order_by_reviews(query) do
    order_by(query, [sandbox: s, stats: stats],
      desc: coalesce(stats.review_count, 0),
      desc: coalesce(stats.rating_count, 0),
      desc_nulls_last: stats.average,
      asc: s.name,
      asc: s.id
    )
  end

  @spec order_by_rating(Ecto.Query.t()) :: Ecto.Query.t()
  def order_by_rating(query) do
    order_by(query, [sandbox: s, stats: stats],
      desc_nulls_last: stats.average,
      desc: coalesce(stats.rating_count, 0),
      asc: s.name,
      asc: s.id
    )
  end

  defp rating_stats do
    from r in ReviewRecord,
      group_by: r.sandbox_id,
      select: %{
        sandbox_id: r.sandbox_id,
        average: avg(r.rating),
        rating_count: count(r.id),
        review_count: count(r.body)
      }
  end

  defp to_entry(row) do
    %DirectoryEntry{
      id: row.id,
      slug: row.slug,
      name: row.name,
      description: present(row.description),
      icon_file: row.icon_file,
      average_rating: average(row.average_rating),
      rating_count: row.rating_count,
      review_count: row.review_count,
      access_stage: row.access_stage,
      dimension: row.dimension,
      verified:
        OpenSbc.Verification.Domain.Host.verifies?(row.website_url, row.verification_domain),
      featured: row.notice == "featured",
      site_state: site_state(row.site_state)
    }
  end

  defp site_state("up"), do: :up
  defp site_state("down"), do: :down
  defp site_state(_state), do: nil

  defp average(nil), do: nil
  defp average(value) when is_number(value), do: value * 1.0

  defp present(nil), do: nil

  defp present(text) when is_binary(text) do
    case String.trim(text) do
      "" -> nil
      trimmed -> trimmed
    end
  end
end
