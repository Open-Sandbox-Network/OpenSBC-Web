defmodule OpenSbc.Community.Application.ListSandboxUpdates do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{ReactionRepository, UpdateRepository}
  alias OpenSbc.Community.Domain.{Paging, Reaction, SandboxAuthority, Update}
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Input.Domain.Excerpt

  @per_page 5
  @preview_length 500

  @spec call(String.t(), Viewer.t() | nil, pos_integer()) :: {:ok, map()} | {:error, :not_found}
  def call(slug, viewer, page) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer) do
      rows =
        UpdateRepository.impl().list_for_sandbox(
          sandbox.id,
          SandboxAuthority.sees_drafts?(sandbox),
          Paging.offset(page, @per_page),
          @per_page + 1
        )

      {updates, has_next} = Paging.split(rows, @per_page)

      tallies =
        ReactionRepository.impl().tally(
          Enum.map(updates, & &1.id),
          SandboxAuthority.viewer_id(viewer)
        )

      {:ok,
       %{
         sandbox: sandbox,
         updates: Enum.map(updates, &present(&1, tallies)),
         has_next: has_next,
         can_post: SandboxAuthority.can_publish?(sandbox),
         publishing_suspended: SandboxAuthority.suspended_owner?(sandbox)
       }}
    end
  end

  defp present(update, tallies) do
    Map.merge(update, %{
      preview: Excerpt.from_markdown(update.content, @preview_length),
      shown_at: Update.shown_at(update),
      reactions: Reaction.tally(Map.get(tallies, update.id, []))
    })
  end
end
