defmodule OpenSbc.Records.Application.Admin.DeclineEventSuggestion do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Records.Application.SuggestionRepository

  @spec call(Viewer.t() | nil, term(), DateTime.t()) :: :ok | {:error, :forbidden | :not_found}
  def call(viewer, id, %DateTime{} = now) do
    repository = SuggestionRepository.impl()

    with true <- Viewer.staff?(viewer) || {:error, :forbidden},
         %{status: :pending} = suggestion <- repository.get(id) || {:error, :not_found} do
      repository.resolve(suggestion.id, :declined, viewer.id, now)
    else
      %{status: _resolved} -> {:error, :not_found}
      error -> error
    end
  end
end
