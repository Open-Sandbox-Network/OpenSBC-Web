defmodule OpenSbc.Directory.Application.Admin.ToggleOwnerSuspension do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Admin.AdminSandboxRepository
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term()) ::
          {:ok, boolean()}
          | {:error, :forbidden | :not_found | {:invalid, [{:base, String.t()}]}}
  def call(viewer, id) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id) do
      case AdminSandboxRepository.impl().toggle_suspension(id) do
        {:ok, suspended} -> {:ok, suspended}
        {:error, :no_owner} -> {:error, {:invalid, [base: "This sandbox has no owner."]}}
        {:error, :not_found} -> {:error, :not_found}
      end
    end
  end
end
