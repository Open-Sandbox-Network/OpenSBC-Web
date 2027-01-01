defmodule OpenSbcWeb.Admin.UserHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  alias OpenSbc.Accounts.Domain.Admin.UserFilters

  embed_templates "user_html/*"

  attr :role, :atom, required: true

  def role_badge(assigns) do
    ~H"""
    <.badge :if={@role == :owner} tone="accent">Owner</.badge>
    <.badge :if={@role == :admin} tone="accent">Administrator</.badge>
    <.badge :if={@role == :support_agent} tone="accent">Support agent</.badge>
    """
  end

  def removal_lines(summary) do
    [
      {summary.reviews, "review and rating", "reviews and ratings"},
      {summary.comments, "sandbox comment", "sandbox comments"},
      {summary.updates, "update they wrote, drafts included",
       "updates they wrote, drafts included"},
      {summary.update_comments, "comment on an update", "comments on updates"},
      {summary.jobs, "job they posted", "jobs they posted"},
      {summary.suggestions, "sandbox suggestion", "sandbox suggestions"},
      {summary.technology_suggestions, "technology suggestion", "technology suggestions"},
      {summary.claims, "sandbox claim", "sandbox claims"},
      {summary.vouches, "vouch given or received", "vouches given or received"},
      {summary.source_links, "source link on their profile", "source links on their profile"}
    ]
    |> Enum.reject(fn {count, _singular, _plural} -> count == 0 end)
    |> Enum.map(fn {count, singular, plural} -> count_noun(count, singular, plural) end)
  end
end
