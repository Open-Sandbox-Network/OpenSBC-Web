defmodule OpenSbc.Community.Application.DeleteUpdateComment do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{UpdateCommentRepository, UpdateRepository}
  alias OpenSbc.Community.Domain.{RecordId, SandboxAuthority, UpdateComment}
  alias OpenSbc.Directory.Application.{FetchSandboxSummary, RecordOwnerActivity}

  @spec call(term(), term(), Viewer.t() | nil) ::
          {:ok, %{sandbox_slug: String.t(), update_id: pos_integer()}}
          | {:error, :not_found | :forbidden}
  def call(update_id, comment_id, viewer) do
    with {:ok, viewer} <- SandboxAuthority.signed_in(viewer),
         {:ok, update_id} <- RecordId.parse(update_id),
         {:ok, comment_id} <- RecordId.parse(comment_id),
         {:ok, comment} <- UpdateCommentRepository.impl().fetch(comment_id),
         :ok <- belongs_to_update(comment, update_id),
         {:ok, update} <- UpdateRepository.impl().fetch(update_id),
         {:ok, sandbox} <- FetchSandboxSummary.call(update.sandbox_id, viewer),
         :ok <- authorise(comment, sandbox, viewer),
         :ok <- UpdateCommentRepository.impl().delete(comment_id) do
      if SandboxAuthority.records_owner_activity?(sandbox) do
        RecordOwnerActivity.call(viewer, sandbox.id, "delete_comment", "comment", comment_id)
      end

      {:ok, %{sandbox_slug: sandbox.slug, update_id: update_id}}
    end
  end

  defp belongs_to_update(%{update_id: update_id}, update_id), do: :ok
  defp belongs_to_update(_comment, _update_id), do: {:error, :not_found}

  defp authorise(comment, sandbox, viewer) do
    moderates? = SandboxAuthority.moderates_comments?(sandbox)

    if UpdateComment.deletable_by?(comment.author_id, viewer.id, moderates?),
      do: :ok,
      else: {:error, :forbidden}
  end
end
