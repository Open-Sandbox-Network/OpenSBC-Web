defmodule OpenSbc.Technologies.Application.StackManagement do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.{FetchSandboxSummary, RecordOwnerActivity}
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Technologies.Domain.StackAccess

  @spec open(String.t(), Viewer.t() | nil) ::
          {:ok, SandboxSummary.t()} | {:error, :not_found | :forbidden}
  def open(_sandbox_slug, nil), do: {:error, :forbidden}

  def open(sandbox_slug, %Viewer{} = viewer) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(sandbox_slug, viewer) do
      if StackAccess.manage?(sandbox, viewer), do: {:ok, sandbox}, else: {:error, :forbidden}
    end
  end

  @spec record(Viewer.t(), SandboxSummary.t(), String.t(), integer() | nil, String.t() | nil) ::
          :ok
  def record(%Viewer{} = viewer, %SandboxSummary{} = sandbox, action, target_id, details) do
    if StackAccess.logs_activity?(viewer),
      do: RecordOwnerActivity.call(viewer, sandbox.id, action, "technology", target_id, details),
      else: :ok
  end
end
