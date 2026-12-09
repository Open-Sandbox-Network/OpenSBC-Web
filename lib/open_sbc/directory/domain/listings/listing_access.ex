defmodule OpenSbc.Directory.Domain.Listings.ListingAccess do
  @moduledoc false

  alias OpenSbc.Directory.Domain.SandboxSummary

  @spec authorize_manage(SandboxSummary.t()) :: :ok | {:error, :forbidden}
  def authorize_manage(%SandboxSummary{} = sandbox) do
    if SandboxSummary.can_manage?(sandbox), do: :ok, else: {:error, :forbidden}
  end

  @spec authorize_edit(SandboxSummary.t()) :: :ok | {:error, :locked | :forbidden}
  def authorize_edit(%SandboxSummary{viewer_is_staff: true}), do: :ok
  def authorize_edit(%SandboxSummary{viewer_owns: true, locked: true}), do: {:error, :locked}
  def authorize_edit(%SandboxSummary{viewer_owns: true}), do: :ok
  def authorize_edit(%SandboxSummary{}), do: {:error, :forbidden}

  @spec locked_for_owner?(SandboxSummary.t()) :: boolean()
  def locked_for_owner?(%SandboxSummary{viewer_owns: true, viewer_is_staff: false, locked: true}),
    do: true

  def locked_for_owner?(%SandboxSummary{}), do: false

  @spec can_compose?(SandboxSummary.t()) :: boolean()
  def can_compose?(%SandboxSummary{viewer_owns: true, owner: %{publishing_suspended: false}}),
    do: true

  def can_compose?(%SandboxSummary{}), do: false
end
