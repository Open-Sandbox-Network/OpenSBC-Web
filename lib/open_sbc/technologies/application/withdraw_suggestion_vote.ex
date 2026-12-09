defmodule OpenSbc.Technologies.Application.WithdrawSuggestionVote do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Protection.Application.CheckRate
  alias OpenSbc.Technologies.Application.{PendingSuggestion, SuggestionRepository}

  @rate_limit 120
  @rate_window_seconds 600

  @spec call(Viewer.t() | nil, term()) ::
          {:ok, %{sandbox_slug: String.t()}}
          | {:error, :not_found | :forbidden | :rate_limited | {:closed, String.t()}}
  def call(nil, _raw_suggestion_id), do: {:error, :forbidden}

  def call(%Viewer{} = viewer, raw_suggestion_id) do
    with {:ok, suggestion_id, sandbox} <- PendingSuggestion.fetch(viewer, raw_suggestion_id),
         :ok <-
           CheckRate.call(
             "technology-suggestion-vote",
             viewer.id,
             @rate_limit,
             @rate_window_seconds
           ) do
      :ok = SuggestionRepository.impl().remove_vote(suggestion_id, viewer.id)
      {:ok, %{sandbox_slug: sandbox.slug}}
    end
  end
end
