defmodule OpenSbcWeb.ProfileHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.ProfileComponents

  alias OpenSbc.Input.Domain.Excerpt
  alias OpenSbc.Profiles.Domain.Profile
  alias OpenSbcWeb.{Markdown, MediaUrls}

  embed_templates "profile_html/*"

  def joined(%DateTime{} = joined_at), do: Calendar.strftime(joined_at, "%B %Y")

  def pronoun(true), do: "you"
  def pronoun(false), do: "they"

  def review_path(review),
    do: ~p"/sandboxes/#{review.sandbox.slug}/reviews" <> "#review-#{review.id}"

  def review_heading(%{title: title}) when is_binary(title) and title != "", do: title
  def review_heading(review), do: "Review of #{review.sandbox.name}"

  def has_content?(profile, owned_sandboxes, sandbox_entries, reviews) do
    profile.bio not in [nil, ""] or owned_sandboxes != [] or sandbox_entries != [] or
      reviews != []
  end
end
