defmodule OpenSbc.Community.Application.CommentOnUpdate do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{UpdateCommentRepository, UpdateRepository}
  alias OpenSbc.Community.Domain.{RecordId, SandboxAuthority, Update, UpdateComment}
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Protection.Application.CheckRate

  @rate_limit 20
  @rate_window_seconds 3600

  @spec call(term(), Viewer.t() | nil, map()) ::
          {:ok, %{sandbox_slug: String.t(), update_id: pos_integer(), comment_id: pos_integer()}}
          | {:error, :not_found | :forbidden | :rate_limited | {:invalid, list()}}
  def call(update_id, viewer, params) do
    with {:ok, viewer} <- SandboxAuthority.signed_in(viewer),
         {:ok, id} <- RecordId.parse(update_id),
         {:ok, update} <- UpdateRepository.impl().fetch(id),
         {:ok, sandbox} <- FetchSandboxSummary.call(update.sandbox_id, viewer),
         :ok <- open_for_comments(update),
         {:ok, fields} <- UpdateComment.validate(params),
         :ok <- CheckRate.call("update-comment", viewer.id, @rate_limit, @rate_window_seconds),
         {:ok, comment_id} <-
           UpdateCommentRepository.impl().insert(%{
             update_id: id,
             author_id: viewer.id,
             content: fields.content
           }) do
      {:ok, %{sandbox_slug: sandbox.slug, update_id: id, comment_id: comment_id}}
    end
  end

  defp open_for_comments(update) do
    if Update.published?(update), do: :ok, else: {:error, :not_found}
  end
end
