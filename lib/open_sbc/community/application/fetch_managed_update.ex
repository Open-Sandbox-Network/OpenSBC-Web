defmodule OpenSbc.Community.Application.FetchManagedUpdate do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{AuthorisePosting, UpdateRepository}
  alias OpenSbc.Community.Domain.RecordId

  @spec call(String.t(), term(), Viewer.t() | nil) ::
          {:ok, %{sandbox: map(), update: map()}} | {:error, :not_found | :forbidden}
  def call(slug, update_id, viewer) do
    with {:ok, id} <- RecordId.parse(update_id),
         {:ok, sandbox} <- AuthorisePosting.call(slug, viewer),
         {:ok, update} <- UpdateRepository.impl().fetch_in_sandbox(id, sandbox.id) do
      {:ok, %{sandbox: sandbox, update: update}}
    end
  end
end
