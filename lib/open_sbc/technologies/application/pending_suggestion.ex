defmodule OpenSbc.Technologies.Application.PendingSuggestion do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Technologies.Application.SuggestionRepository
  alias OpenSbc.Technologies.Domain.FormInput

  @spec fetch(Viewer.t(), term()) ::
          {:ok, pos_integer(), SandboxSummary.t()}
          | {:error, :not_found | {:closed, String.t()}}
  def fetch(%Viewer{} = viewer, raw_id) do
    with {:ok, id} <- suggestion_id(raw_id),
         {:ok, state} <- SuggestionRepository.impl().fetch_state(id),
         {:ok, sandbox} <- FetchSandboxSummary.call(state.sandbox_id, viewer) do
      if state.status == "pending",
        do: {:ok, id, sandbox},
        else: {:error, {:closed, sandbox.slug}}
    end
  end

  defp suggestion_id(raw_id) do
    case FormInput.positive_integer(raw_id) do
      {:ok, id} -> {:ok, id}
      _missing -> {:error, :not_found}
    end
  end
end
