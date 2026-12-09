defmodule OpenSbc.Community.Application.Comments.DeleteSandboxComment do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.Comments.CommentRepository
  alias OpenSbc.Directory.Application.{FetchSandboxSummary, RecordOwnerActivity}
  alias OpenSbc.Directory.Domain.{CommentRules, RecordId, SandboxSummary}

  @spec call(Viewer.t() | nil, String.t(), term()) ::
          {:ok, SandboxSummary.t()} | {:error, :not_found | :forbidden | :comment_not_found}
  def call(%Viewer{} = viewer, slug, comment_id) do
    with {:ok, summary} <- FetchSandboxSummary.call(slug, viewer),
         {:ok, comment} <- find(comment_id, summary.id),
         true <-
           CommentRules.can_remove?(summary, viewer.id, comment.user_id) || {:error, :forbidden},
         :ok <- CommentRepository.impl().delete(comment.id) do
      if summary.viewer_owns do
        RecordOwnerActivity.call(
          viewer,
          summary.id,
          "delete_comment",
          "comment",
          comment.id,
          String.slice(comment.body, 0, 200)
        )
      end

      {:ok, summary}
    end
  end

  def call(_viewer, _slug, _comment_id), do: {:error, :forbidden}

  defp find(comment_id, sandbox_id) do
    with {:ok, id} <- RecordId.parse(comment_id),
         %{sandbox_id: ^sandbox_id} = comment <- CommentRepository.impl().get(id) do
      {:ok, comment}
    else
      _missing -> {:error, :comment_not_found}
    end
  end
end
