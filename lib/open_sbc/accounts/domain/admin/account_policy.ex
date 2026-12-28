defmodule OpenSbc.Accounts.Domain.Admin.AccountPolicy do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer

  @spec require_staff(Viewer.t() | nil) :: :ok | {:error, :forbidden}
  def require_staff(viewer) do
    if Viewer.staff?(viewer), do: :ok, else: {:error, :forbidden}
  end

  @spec allow(boolean()) :: :ok | {:error, :forbidden}
  def allow(true), do: :ok
  def allow(false), do: {:error, :forbidden}

  @spec can_edit_account?(Viewer.t(), pos_integer(), Viewer.role()) :: boolean()
  def can_edit_account?(%Viewer{role: :owner}, _target_id, _target_role), do: true
  def can_edit_account?(%Viewer{role: :admin, id: id}, id, _target_role), do: true
  def can_edit_account?(%Viewer{role: :admin}, _target_id, :user), do: true
  def can_edit_account?(_viewer, _target_id, _target_role), do: false

  @spec can_change_role?(Viewer.t(), Viewer.role()) :: boolean()
  def can_change_role?(%Viewer{role: :owner}, target_role),
    do: target_role in [:user, :support_agent, :admin]

  def can_change_role?(_viewer, _target_role), do: false

  @spec can_restore_access?(Viewer.t(), Viewer.role()) :: boolean()
  def can_restore_access?(%Viewer{role: :owner}, target_role),
    do: target_role in [:user, :support_agent, :admin]

  def can_restore_access?(%Viewer{role: :admin}, target_role), do: target_role == :user
  def can_restore_access?(_viewer, _target_role), do: false

  @spec can_delete?(Viewer.t(), Viewer.role()) :: boolean()
  def can_delete?(%Viewer{role: :owner}, target_role),
    do: target_role in [:user, :support_agent, :admin]

  def can_delete?(_viewer, _target_role), do: false

  @spec assignable_role(term()) ::
          {:ok, :user | :support_agent | :admin} | {:error, {:invalid, [{:role, String.t()}]}}
  def assignable_role("admin"), do: {:ok, :admin}
  def assignable_role("support_agent"), do: {:ok, :support_agent}
  def assignable_role("user"), do: {:ok, :user}
  def assignable_role(_role), do: {:error, {:invalid, [role: "Choose a role for this account."]}}
end
