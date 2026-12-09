defmodule OpenSbc.Community.Application.ShowUpdate do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer

  alias OpenSbc.Community.Application.{
    ReactionRepository,
    UpdateCommentRepository,
    UpdateRepository
  }

  alias OpenSbc.Community.Domain.{Reaction, RecordId, SandboxAuthority, Update, UpdateComment}
  alias OpenSbc.Directory.Application.FetchSandboxSummary

  @comment_limit 100

  @spec call(term(), Viewer.t() | nil) :: {:ok, map()} | {:error, :not_found}
  def call(update_id, viewer) do
    with {:ok, id} <- RecordId.parse(update_id),
         {:ok, update} <- UpdateRepository.impl().fetch(id),
         {:ok, sandbox} <- FetchSandboxSummary.call(update.sandbox_id, viewer),
         :ok <- visible(update, sandbox) do
      viewer_id = SandboxAuthority.viewer_id(viewer)
      moderates? = SandboxAuthority.moderates_comments?(sandbox)
      comments = UpdateCommentRepository.impl().latest(id, @comment_limit)
      tallies = ReactionRepository.impl().tally([id], viewer_id)

      {:ok,
       %{
         sandbox: sandbox,
         update: update,
         shown_at: Update.shown_at(update),
         edited: Update.edited?(update),
         reactions: Reaction.tally(Map.get(tallies, id, [])),
         comments:
           Enum.map(comments, fn comment ->
             Map.put(
               comment,
               :can_delete,
               UpdateComment.deletable_by?(comment.author_id, viewer_id, moderates?)
             )
           end),
         comments_truncated: update.comment_count > length(comments),
         can_manage: SandboxAuthority.can_publish?(sandbox),
         publishing_suspended: SandboxAuthority.suspended_owner?(sandbox)
       }}
    end
  end

  defp visible(update, sandbox) do
    if Update.published?(update) or SandboxAuthority.sees_drafts?(sandbox),
      do: :ok,
      else: {:error, :not_found}
  end
end
