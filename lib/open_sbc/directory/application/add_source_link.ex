defmodule OpenSbc.Directory.Application.AddSourceLink do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer

  alias OpenSbc.Directory.Application.{
    FetchSandboxSummary,
    RecordOwnerActivity,
    SourceLinkRepository
  }

  alias OpenSbc.Directory.Domain.{SandboxSummary, SourceLinkRules}
  alias OpenSbc.Profiles.Domain.SourceLink

  @type params :: %{optional(:url) => term(), optional(:label) => term()}

  @spec call(Viewer.t() | nil, String.t(), params()) ::
          {:ok, SandboxSummary.t()}
          | {:error, :not_found | :forbidden | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, slug, params) when is_map(params) do
    with {:ok, summary} <- FetchSandboxSummary.call(slug, viewer),
         true <- SourceLinkRules.can_manage?(summary) || {:error, :forbidden},
         {:ok, fields} <- SourceLinkRules.clean(Map.get(params, :url), Map.get(params, :label)),
         {:ok, parsed} <- parse(fields.url),
         :ok <- check_room(summary.id),
         {:ok, link_id} <- insert(summary, viewer, parsed, fields.label) do
      if not summary.viewer_is_staff do
        RecordOwnerActivity.call(
          viewer,
          summary.id,
          "add_source_link",
          "source_link",
          link_id,
          parsed.url
        )
      end

      {:ok, summary}
    end
  end

  def call(_viewer, _slug, _params), do: {:error, :forbidden}

  defp parse(url) do
    case SourceLink.parse(url) do
      {:ok, parsed} -> {:ok, parsed}
      {:error, message} -> {:error, {:invalid, [url: message]}}
    end
  end

  defp check_room(sandbox_id) do
    if SourceLinkRepository.impl().count(sandbox_id) < SourceLinkRules.max_links(),
      do: :ok,
      else: {:error, {:invalid, [url: SourceLinkRules.full_message()]}}
  end

  defp insert(summary, viewer, parsed, label) do
    link = %{
      sandbox_id: summary.id,
      url: parsed.url,
      host: parsed.host,
      forge: parsed.forge,
      handle: parsed.handle,
      repo: parsed.repo,
      label: label,
      added_by_id: viewer.id
    }

    case SourceLinkRepository.impl().insert(link) do
      {:ok, link_id} -> {:ok, link_id}
      {:error, :duplicate} -> {:error, {:invalid, [url: SourceLinkRules.duplicate_message()]}}
    end
  end
end
