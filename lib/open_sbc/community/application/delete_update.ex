defmodule OpenSbc.Community.Application.DeleteUpdate do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{FetchManagedUpdate, UpdateRepository}
  alias OpenSbc.Community.Domain.SandboxAuthority
  alias OpenSbc.Directory.Application.RecordOwnerActivity

  @spec call(String.t(), term(), Viewer.t() | nil) ::
          {:ok, map()} | {:error, :not_found | :forbidden}
  def call(slug, update_id, viewer) do
    with {:ok, %{sandbox: sandbox, update: update}} <-
           FetchManagedUpdate.call(slug, update_id, viewer),
         :ok <- UpdateRepository.impl().delete(update.id) do
      if SandboxAuthority.records_owner_activity?(sandbox) do
        RecordOwnerActivity.call(viewer, sandbox.id, "delete_update", "update", update.id)
      end

      {:ok, sandbox}
    end
  end
end
