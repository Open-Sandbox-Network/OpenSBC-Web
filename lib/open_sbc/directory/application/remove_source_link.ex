defmodule OpenSbc.Directory.Application.RemoveSourceLink do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer

  alias OpenSbc.Directory.Application.{
    FetchSandboxSummary,
    RecordOwnerActivity,
    SourceLinkRepository
  }

  alias OpenSbc.Directory.Domain.{RecordId, SandboxSummary, SourceLinkRules}

  @spec call(Viewer.t() | nil, String.t(), term()) ::
          {:ok, SandboxSummary.t()} | {:error, :not_found | :forbidden | :link_not_found}
  def call(%Viewer{} = viewer, slug, link_id) do
    with {:ok, summary} <- FetchSandboxSummary.call(slug, viewer),
         true <- SourceLinkRules.can_manage?(summary) || {:error, :forbidden},
         {:ok, id} <- link_id(link_id),
         :ok <- delete(summary.id, id) do
      if not summary.viewer_is_staff do
        RecordOwnerActivity.call(viewer, summary.id, "remove_source_link", "source_link", id)
      end

      {:ok, summary}
    end
  end

  def call(_viewer, _slug, _link_id), do: {:error, :forbidden}

  defp link_id(value) do
    case RecordId.parse(value) do
      {:ok, id} -> {:ok, id}
      {:error, :not_found} -> {:error, :link_not_found}
    end
  end

  defp delete(sandbox_id, link_id) do
    case SourceLinkRepository.impl().delete(sandbox_id, link_id) do
      :ok -> :ok
      {:error, :not_found} -> {:error, :link_not_found}
    end
  end
end
