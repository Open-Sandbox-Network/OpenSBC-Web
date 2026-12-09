defmodule OpenSbc.Community.Domain.SandboxAuthority do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Domain.SandboxSummary

  @spec signed_in(Viewer.t() | nil) :: {:ok, Viewer.t()} | {:error, :forbidden}
  def signed_in(%Viewer{} = viewer), do: {:ok, viewer}
  def signed_in(_viewer), do: {:error, :forbidden}

  @spec viewer_id(Viewer.t() | nil) :: pos_integer() | nil
  def viewer_id(%Viewer{id: id}), do: id
  def viewer_id(_viewer), do: nil

  @spec sees_drafts?(SandboxSummary.t()) :: boolean()
  def sees_drafts?(%SandboxSummary{} = sandbox), do: SandboxSummary.can_manage?(sandbox)

  @spec can_publish?(SandboxSummary.t()) :: boolean()
  def can_publish?(%SandboxSummary{viewer_is_staff: true}), do: true

  def can_publish?(%SandboxSummary{viewer_owns: true} = sandbox),
    do: not publishing_suspended?(sandbox)

  def can_publish?(%SandboxSummary{}), do: false

  @spec authorise_publishing(SandboxSummary.t()) :: :ok | {:error, :forbidden}
  def authorise_publishing(%SandboxSummary{} = sandbox) do
    if can_publish?(sandbox), do: :ok, else: {:error, :forbidden}
  end

  @spec suspended_owner?(SandboxSummary.t()) :: boolean()
  def suspended_owner?(%SandboxSummary{viewer_owns: true, viewer_is_staff: false} = sandbox),
    do: publishing_suspended?(sandbox)

  def suspended_owner?(%SandboxSummary{}), do: false

  @spec moderates_comments?(SandboxSummary.t()) :: boolean()
  def moderates_comments?(%SandboxSummary{} = sandbox), do: SandboxSummary.can_manage?(sandbox)

  @spec records_owner_activity?(SandboxSummary.t()) :: boolean()
  def records_owner_activity?(%SandboxSummary{viewer_owns: owns}), do: owns

  defp publishing_suspended?(%SandboxSummary{owner: %{publishing_suspended: true}}), do: true
  defp publishing_suspended?(%SandboxSummary{}), do: false
end
