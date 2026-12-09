defmodule OpenSbc.Community.Application.ListSandboxSuggestions do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.SuggestionRepository
  alias OpenSbc.Community.Domain.{Paging, SandboxAuthority, Suggestion}
  alias OpenSbc.Directory.Application.FetchSandboxSummary

  @per_page 20
  @decided_limit 10

  @spec call(String.t(), Viewer.t() | nil, pos_integer()) :: {:ok, map()} | {:error, :not_found}
  def call(slug, viewer, page) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer) do
      repository = SuggestionRepository.impl()

      {pending, has_next} =
        sandbox.id
        |> repository.pending(
          SandboxAuthority.viewer_id(viewer),
          Paging.offset(page, @per_page),
          @per_page + 1
        )
        |> Paging.split(@per_page)

      {:ok,
       %{
         sandbox: sandbox,
         pending: pending,
         has_next: has_next,
         decided: decided(repository, sandbox.id, page),
         can_suggest: can_suggest?(viewer),
         suggestions_banned: banned?(viewer)
       }}
    end
  end

  defp decided(repository, sandbox_id, 1) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    repository.recently_decided(sandbox_id, Suggestion.decided_since(now), @decided_limit)
  end

  defp decided(_repository, _sandbox_id, _page), do: []

  defp can_suggest?(%Viewer{suggestions_banned: banned}), do: not banned
  defp can_suggest?(_viewer), do: false

  defp banned?(%Viewer{suggestions_banned: banned}), do: banned
  defp banned?(_viewer), do: false
end
