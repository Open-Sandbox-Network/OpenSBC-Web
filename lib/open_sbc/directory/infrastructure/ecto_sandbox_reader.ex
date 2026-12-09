defmodule OpenSbc.Directory.Infrastructure.EctoSandboxReader do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.SandboxReader

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Directory.Infrastructure.{OwnerRecord, SandboxRecord}
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo

  @impl true
  def summary_by_slug(slug), do: fetch(from(s in SandboxRecord, where: s.slug == ^slug))

  @impl true
  def summary_by_id(id), do: fetch(from(s in SandboxRecord, where: s.id == ^id))

  defp fetch(base) do
    query =
      from s in base,
        left_join: icon in MediaRecord,
        on: icon.id == s.icon_media_id,
        left_join: banner in MediaRecord,
        on: banner.id == s.banner_media_id,
        left_join: o in OwnerRecord,
        on: o.sandbox_id == s.id,
        left_join: u in UserRecord,
        on: u.id == o.user_id,
        left_join: v in "sandbox_verifications",
        on: v.sandbox_id == s.id,
        select: %{
          sandbox: s,
          icon_file: coalesce(icon.display_file, icon.original_file),
          banner_file: coalesce(banner.display_file, banner.original_file),
          owner: o,
          owner_username: u.username,
          owner_display_name: u.display_name,
          verification_status: v.status,
          verification_domain: v.domain
        }

    case Repo.one(query) do
      nil -> {:error, :not_found}
      row -> {:ok, to_summary(row)}
    end
  end

  defp to_summary(%{sandbox: s} = row) do
    {average, rating_count, review_count} = rating_stats(s.id)

    %SandboxSummary{
      id: s.id,
      slug: s.slug,
      name: s.name,
      description: s.description,
      tags: SandboxSummary.split_tags(s.tags),
      website_url: s.website_url,
      website_status: s.website_status,
      client_status: s.client_status,
      dimension: s.dimension,
      access_stage: s.access_stage,
      notice: s.notice,
      community_notice: s.community_notice,
      discord_invite: s.discord_invite,
      community_url: s.community_url,
      icon_file: row.icon_file,
      banner_file: row.banner_file,
      published: s.published,
      shut_down_on: s.shut_down_on,
      shutdown_record_id: s.shutdown_record_id,
      locked: s.locked,
      verified:
        row.verification_status == "verified" and
          OpenSbc.Verification.Domain.Host.verifies?(s.website_url, row.verification_domain),
      average_rating: average,
      rating_count: rating_count,
      review_count: review_count,
      owner: owner(row),
      counts: counts(s.id)
    }
  end

  defp owner(%{owner: nil}), do: nil

  defp owner(%{owner: %OwnerRecord{} = owner} = row) do
    %{
      user_id: owner.user_id,
      username: row.owner_username,
      display_name: row.owner_display_name,
      active: owner.active,
      publishing_suspended: owner.publishing_suspended
    }
  end

  defp rating_stats(sandbox_id) do
    query =
      from r in "reviews",
        where: r.sandbox_id == ^sandbox_id,
        select: {avg(r.rating), count(r.id), count(r.body)}

    {average, ratings, reviews} = Repo.one(query)
    {average && average * 1.0, ratings, reviews}
  end

  defp counts(sandbox_id) do
    updates =
      from(u in "sandbox_updates",
        where: u.sandbox_id == ^sandbox_id and u.status == "published",
        select: count()
      )

    jobs =
      from(j in "sandbox_jobs",
        where: j.sandbox_id == ^sandbox_id and j.status == "open",
        select: count()
      )

    technologies =
      from(t in "sandbox_technologies",
        where: t.sandbox_id == ^sandbox_id,
        select: count(t.technology_id, :distinct)
      )

    suggestions =
      from(s in "sandbox_suggestions",
        where: s.sandbox_id == ^sandbox_id and s.status == "pending",
        select: count()
      )

    %{
      updates: Repo.one(updates),
      jobs: Repo.one(jobs),
      technologies: Repo.one(technologies),
      suggestions: Repo.one(suggestions)
    }
  end
end
