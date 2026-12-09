defmodule OpenSbc.Reviews.Infrastructure.EctoReviewReader do
  @moduledoc false

  @behaviour OpenSbc.Reviews.Application.ReviewReader

  import Ecto.Query

  require OpenSbc.Search.Infrastructure.FullText

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Search.Infrastructure.FullText
  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo
  alias OpenSbc.Reviews.Domain.{Review, ReviewEmbed, ReviewFilter}
  alias OpenSbc.Reviews.Infrastructure.{ReviewRecord, ReviewVoteRecord}

  @stars [1, 2, 3, 4, 5]

  @impl true
  def distribution(sandbox_id) do
    counts =
      from(r in ReviewRecord,
        where: r.sandbox_id == ^sandbox_id,
        group_by: r.rating,
        select: {r.rating, count(r.id)}
      )
      |> Repo.all()
      |> Map.new()

    Map.new(@stars, &{&1, Map.get(counts, &1, 0)})
  end

  @impl true
  def featured(sandbox_id, viewer_id, limit) do
    sandbox_id
    |> written_reviews(viewer_id)
    |> where([review: r], r.featured)
    |> order_by([review: r], desc: r.written_at, desc: r.id)
    |> limit(^limit)
    |> Repo.all()
    |> Enum.map(&to_review/1)
  end

  @impl true
  def page(sandbox_id, %ReviewFilter{} = filter, viewer_id, excluded_ids, limit, offset) do
    sandbox_id
    |> written_reviews(viewer_id)
    |> exclude_ids(excluded_ids)
    |> filter_stars(filter.stars)
    |> search(filter.query)
    |> sort(filter.sort)
    |> limit(^limit)
    |> offset(^offset)
    |> Repo.all()
    |> Enum.map(&to_review/1)
  end

  @impl true
  def review(review_id, viewer_id) do
    query = where(review_query(viewer_id), [review: r], r.id == ^review_id)

    case Repo.one(query) do
      nil -> {:error, :not_found}
      row -> {:ok, to_review(row)}
    end
  end

  @impl true
  def by_author(sandbox_id, user_id) do
    query =
      where(
        review_query(user_id),
        [review: r],
        r.sandbox_id == ^sandbox_id and r.user_id == ^user_id
      )

    case Repo.one(query) do
      nil -> nil
      row -> to_review(row)
    end
  end

  @impl true
  def embed(sandbox_id, limit) do
    query =
      from s in SandboxRecord,
        left_join: icon in MediaRecord,
        on: icon.id == s.icon_media_id,
        where: s.id == ^sandbox_id and s.published,
        select: %{
          id: s.id,
          slug: s.slug,
          name: s.name,
          icon_file: coalesce(icon.display_file, icon.original_file)
        }

    case Repo.one(query) do
      nil -> {:error, :not_found}
      sandbox -> {:ok, build_embed(sandbox, limit)}
    end
  end

  defp build_embed(sandbox, limit) do
    {average, rating_count, review_count} =
      Repo.one(
        from r in ReviewRecord,
          where: r.sandbox_id == ^sandbox.id,
          select: {avg(r.rating), count(r.id), count(r.body)}
      )

    reviews =
      sandbox.id
      |> written_reviews(nil)
      |> order_by([review: r], desc: r.featured, desc: r.written_at, desc: r.id)
      |> limit(^limit)
      |> Repo.all()
      |> Enum.map(&to_review/1)

    %ReviewEmbed{
      sandbox_id: sandbox.id,
      slug: sandbox.slug,
      name: sandbox.name,
      icon_file: sandbox.icon_file,
      average_rating: average && average * 1.0,
      rating_count: rating_count,
      review_count: review_count,
      reviews: reviews
    }
  end

  defp written_reviews(sandbox_id, viewer_id) do
    where(
      review_query(viewer_id),
      [review: r],
      r.sandbox_id == ^sandbox_id and not is_nil(r.body)
    )
  end

  defp review_query(viewer_id) do
    voter_id = viewer_id || 0

    helpful_counts =
      from v in ReviewVoteRecord,
        group_by: v.review_id,
        select: %{review_id: v.review_id, total: count(v.user_id)}

    from r in ReviewRecord,
      as: :review,
      join: author in UserRecord,
      as: :author,
      on: author.id == r.user_id,
      left_join: author_avatar in MediaRecord,
      on: author_avatar.id == author.avatar_media_id,
      left_join: helpful in subquery(helpful_counts),
      as: :helpful,
      on: helpful.review_id == r.id,
      left_join: own_vote in ReviewVoteRecord,
      on: own_vote.review_id == r.id and own_vote.user_id == ^voter_id,
      left_join: responder in UserRecord,
      on: responder.id == r.owner_response_by_id,
      left_join: responder_avatar in MediaRecord,
      on: responder_avatar.id == responder.avatar_media_id,
      select: %{
        review: r,
        author_username: author.username,
        author_display_name: author.display_name,
        author_avatar_file: coalesce(author_avatar.display_file, author_avatar.original_file),
        helpful_count: coalesce(helpful.total, 0),
        own_vote_user_id: own_vote.user_id,
        responder_username: responder.username,
        responder_display_name: responder.display_name,
        responder_avatar_file:
          coalesce(responder_avatar.display_file, responder_avatar.original_file)
      }
  end

  defp exclude_ids(query, []), do: query
  defp exclude_ids(query, ids), do: where(query, [review: r], r.id not in ^ids)

  defp filter_stars(query, nil), do: query
  defp filter_stars(query, stars), do: where(query, [review: r], r.rating == ^stars)

  defp search(query, nil), do: query

  defp search(query, text) do
    case {FullText.phrase(text, ~w(title body)), FullText.phrase(text)} do
      {{:indexed, review_phrase}, {:indexed, author_phrase}} ->
        where(
          query,
          [review: r, author: a],
          FullText.indexed(r.id, "review_search", ^review_phrase) or
            FullText.indexed(a.id, "user_search", ^author_phrase)
        )

      {{:scan, needle}, _short} ->
        pattern = "%" <> escape_like(needle) <> "%"

        where(
          query,
          [review: r, author: a],
          fragment(
            "lower(coalesce(?, '') || ' ' || coalesce(?, '') || ' ' || coalesce(?, '') || ' ' || coalesce(?, '')) LIKE ? ESCAPE '\\'",
            r.title,
            r.body,
            a.username,
            a.display_name,
            ^pattern
          )
        )
    end
  end

  defp escape_like(text), do: String.replace(text, ["\\", "%", "_"], &("\\" <> &1))

  defp sort(query, :helpful),
    do:
      order_by(query, [review: r, helpful: h],
        desc: coalesce(h.total, 0),
        desc: r.written_at,
        desc: r.id
      )

  defp sort(query, :newest), do: order_by(query, [review: r], desc: r.written_at, desc: r.id)
  defp sort(query, :oldest), do: order_by(query, [review: r], asc: r.written_at, asc: r.id)

  defp sort(query, :highest),
    do:
      order_by(query, [review: r, helpful: h],
        desc: r.rating,
        desc: coalesce(h.total, 0),
        desc: r.written_at,
        desc: r.id
      )

  defp sort(query, :lowest),
    do:
      order_by(query, [review: r, helpful: h],
        asc: r.rating,
        desc: coalesce(h.total, 0),
        desc: r.written_at,
        desc: r.id
      )

  defp to_review(%{review: %ReviewRecord{} = record} = row) do
    %Review{
      id: record.id,
      sandbox_id: record.sandbox_id,
      user_id: record.user_id,
      rating: record.rating,
      title: record.title,
      body: record.body,
      pros: record.pros,
      cons: record.cons,
      personal_experience: record.personal_experience,
      featured: record.featured,
      written_at: record.written_at,
      author: %{
        username: row.author_username,
        display_name: row.author_display_name,
        avatar_file: row.author_avatar_file
      },
      helpful_count: row.helpful_count,
      viewer_voted: row.own_vote_user_id != nil,
      owner_response: owner_response(record, row)
    }
  end

  defp owner_response(%ReviewRecord{owner_response: nil}, _row), do: nil

  defp owner_response(%ReviewRecord{} = record, row) do
    %{body: record.owner_response, at: record.owner_response_at, author: responder(row)}
  end

  defp responder(%{responder_username: nil}), do: nil

  defp responder(row) do
    %{
      username: row.responder_username,
      display_name: row.responder_display_name,
      avatar_file: row.responder_avatar_file
    }
  end
end
