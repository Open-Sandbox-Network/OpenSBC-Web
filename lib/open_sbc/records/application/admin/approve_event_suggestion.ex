defmodule OpenSbc.Records.Application.Admin.ApproveEventSuggestion do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Records.Application.{DraftRepository, SuggestionRepository}
  alias OpenSbc.Records.Domain.Draft

  @spec call(Viewer.t() | nil, term(), DateTime.t()) ::
          {:ok, String.t()} | {:error, :forbidden | :not_found}
  def call(viewer, id, %DateTime{} = now) do
    with true <- Viewer.staff?(viewer) || {:error, :forbidden},
         %{status: :pending} = suggestion <-
           SuggestionRepository.impl().get(id) || {:error, :not_found} do
      {token, draft} =
        Draft.new(
          viewer.id,
          suggestion.sandbox_id,
          :suggestion,
          %{"suggestion_id" => suggestion.id},
          now
        )

      :ok = DraftRepository.impl().save(draft)
      {:ok, token}
    else
      %{status: _resolved} -> {:error, :not_found}
      error -> error
    end
  end
end
