defmodule OpenSbc.Records.Application.Admin.ReviewEventSuggestion do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Records.Application.{DraftRepository, SuggestionRepository}
  alias OpenSbc.Records.Domain.Draft

  @spec list(Viewer.t() | nil) ::
          {:ok, [SuggestionRepository.suggestion()]} | {:error, :forbidden}
  def list(viewer) do
    if Viewer.staff?(viewer),
      do: {:ok, SuggestionRepository.impl().pending()},
      else: {:error, :forbidden}
  end

  @spec approve(Viewer.t() | nil, term(), DateTime.t()) ::
          {:ok, String.t()} | {:error, :forbidden | :not_found}
  def approve(viewer, id, %DateTime{} = now) do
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

  @spec decline(Viewer.t() | nil, term(), DateTime.t()) :: :ok | {:error, :forbidden | :not_found}
  def decline(viewer, id, %DateTime{} = now) do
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
