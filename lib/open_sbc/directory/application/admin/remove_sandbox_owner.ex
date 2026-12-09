defmodule OpenSbc.Directory.Application.Admin.RemoveSandboxOwner do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Admin.AdminSandboxRepository
  alias OpenSbc.Records.Application.LogOwnershipChange
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term()) ::
          {:ok, pos_integer()}
          | {:error, :forbidden | :not_found | {:invalid, [{:base, String.t()}]}}
  def call(viewer, id) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id) do
      case AdminSandboxRepository.impl().remove_owner(id, viewer.id) do
        :ok ->
          :ok = LogOwnershipChange.call(id, :removed, viewer.id, DateTime.utc_now())
          {:ok, id}

        {:error, :no_owner} ->
          {:error, {:invalid, [base: "This sandbox has no owner."]}}

        {:error, :not_found} ->
          {:error, :not_found}
      end
    end
  end
end
