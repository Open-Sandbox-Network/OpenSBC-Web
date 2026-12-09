defmodule OpenSbc.Directory.Application.Admin.DeleteSandbox do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Admin.AdminSandboxRepository
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term(), boolean()) ::
          {:ok, String.t()}
          | {:error, :forbidden | :not_found | {:invalid, [{:confirm, String.t()}]}}
  def call(viewer, id, confirmed) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         :ok <- confirmation(confirmed) do
      AdminSandboxRepository.impl().delete(id)
    end
  end

  defp confirmation(true), do: :ok

  defp confirmation(_confirmed) do
    {:error,
     {:invalid, [confirm: "Tick the box to confirm that you want to delete this sandbox."]}}
  end
end
