defmodule OpenSbc.Directory.Application.Admin.FetchSandboxEditor do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Admin.AdminSandboxRepository
  alias OpenSbc.Directory.Domain.Admin.EditHistory
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term()) ::
          {:ok, AdminSandboxRepository.editor()} | {:error, :forbidden | :not_found}
  def call(viewer, id) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, editor} <- AdminSandboxRepository.impl().editor(id) do
      {:ok, %{editor | history: Enum.map(editor.history, &describe/1)}}
    end
  end

  defp describe(entry), do: Map.put(entry, :changes, EditHistory.describe(entry.fields))
end
