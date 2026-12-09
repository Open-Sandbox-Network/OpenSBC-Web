defmodule OpenSbc.Records.Application.Admin.ListEventSuggestions do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Records.Application.SuggestionRepository

  @spec call(Viewer.t() | nil) ::
          {:ok, [SuggestionRepository.suggestion()]} | {:error, :forbidden}
  def call(viewer) do
    if Viewer.staff?(viewer),
      do: {:ok, SuggestionRepository.impl().pending()},
      else: {:error, :forbidden}
  end
end
