defmodule OpenSbc.Community.Application.VoteForSuggestion do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.SuggestionRepository
  alias OpenSbc.Community.Domain.{RecordId, SandboxAuthority, Suggestion}
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Protection.Application.CheckRate

  @rate_limit 120
  @rate_window_seconds 600

  @spec call(term(), Viewer.t() | nil) ::
          {:ok, %{sandbox_slug: String.t()}}
          | {:error, :not_found | :forbidden | :rate_limited | :voting_closed}
  def call(suggestion_id, viewer) do
    with {:ok, viewer} <- SandboxAuthority.signed_in(viewer),
         {:ok, id} <- RecordId.parse(suggestion_id),
         {:ok, suggestion} <- SuggestionRepository.impl().fetch(id),
         {:ok, sandbox} <- FetchSandboxSummary.call(suggestion.sandbox_id, viewer),
         :ok <- open_for_votes(suggestion),
         :ok <- CheckRate.call("suggestion-vote", viewer.id, @rate_limit, @rate_window_seconds),
         :ok <- SuggestionRepository.impl().add_vote(id, viewer.id) do
      {:ok, %{sandbox_slug: sandbox.slug}}
    end
  end

  defp open_for_votes(suggestion) do
    if Suggestion.open_for_votes?(suggestion), do: :ok, else: {:error, :voting_closed}
  end
end
