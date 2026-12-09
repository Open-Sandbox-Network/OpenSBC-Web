defmodule OpenSbc.Technologies.Domain.StackAccess do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Domain.SandboxSummary

  @spec manage?(SandboxSummary.t(), Viewer.t() | nil) :: boolean()
  def manage?(_sandbox, nil), do: false

  def manage?(%SandboxSummary{} = sandbox, %Viewer{} = viewer),
    do: Viewer.staff?(viewer) or publishing_owner?(sandbox, viewer)

  @spec create_missing?(Viewer.t()) :: boolean()
  def create_missing?(viewer), do: Viewer.staff?(viewer)

  @spec logs_activity?(Viewer.t()) :: boolean()
  def logs_activity?(viewer), do: not Viewer.staff?(viewer)

  @spec suggest?(Viewer.t() | nil) :: boolean()
  def suggest?(nil), do: false
  def suggest?(%Viewer{suggestions_banned: banned}), do: banned != true

  defp publishing_owner?(
         %SandboxSummary{owner: %{active: true, publishing_suspended: false, user_id: user_id}},
         %Viewer{id: user_id}
       ),
       do: true

  defp publishing_owner?(_sandbox, _viewer), do: false
end
