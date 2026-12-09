defmodule OpenSbc.Community.Application.SubmitSuggestion do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.SuggestionRepository
  alias OpenSbc.Community.Domain.{SandboxAuthority, Suggestion}
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Protection.Application.CheckRate

  @rate_limit 10
  @rate_window_seconds 3600

  @spec call(String.t(), Viewer.t() | nil, map()) ::
          {:ok, %{sandbox: map(), suggestion_id: pos_integer()}}
          | {:error, :not_found | :forbidden | :rate_limited | {:invalid, list()}}
  def call(slug, viewer, params) do
    with {:ok, viewer} <- SandboxAuthority.signed_in(viewer),
         {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         :ok <- allowed(viewer),
         {:ok, fields} <- Suggestion.validate(params),
         :ok <-
           CheckRate.call("sandbox-suggestion", viewer.id, @rate_limit, @rate_window_seconds),
         {:ok, suggestion_id} <-
           SuggestionRepository.impl().insert(
             Map.merge(fields, %{sandbox_id: sandbox.id, user_id: viewer.id})
           ) do
      {:ok, %{sandbox: sandbox, suggestion_id: suggestion_id}}
    end
  end

  defp allowed(%Viewer{suggestions_banned: true}), do: {:error, :forbidden}
  defp allowed(%Viewer{}), do: :ok
end
