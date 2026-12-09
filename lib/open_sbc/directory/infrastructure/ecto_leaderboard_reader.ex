defmodule OpenSbc.Directory.Infrastructure.EctoLeaderboardReader do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.LeaderboardReader

  import Ecto.Query

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo
  alias OpenSbc.Reviews.Infrastructure.ReviewRecord

  @impl true
  def rated_sandboxes(minimum_review_length) do
    Repo.all(
      from s in SandboxRecord,
        join: totals in subquery(rating_totals(minimum_review_length)),
        on: totals.sandbox_id == s.id,
        left_join: icon in MediaRecord,
        on: icon.id == s.icon_media_id,
        where: s.published,
        select: %{
          id: s.id,
          slug: s.slug,
          name: s.name,
          icon_file: coalesce(icon.display_file, icon.original_file),
          rating_sum: totals.rating_sum,
          rating_count: totals.rating_count,
          review_count: totals.review_count
        }
    )
  end

  defp rating_totals(nil), do: totals(ReviewRecord)

  defp rating_totals(minimum_review_length) do
    ReviewRecord
    |> where([r], fragment("length(trim(coalesce(?, ''))) >= ?", r.body, ^minimum_review_length))
    |> totals()
  end

  defp totals(reviews) do
    from r in reviews,
      group_by: r.sandbox_id,
      select: %{
        sandbox_id: r.sandbox_id,
        rating_sum: sum(r.rating),
        rating_count: count(r.id),
        review_count: count(r.body)
      }
  end
end
