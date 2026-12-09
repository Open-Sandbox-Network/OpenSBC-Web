defmodule OpenSbc.Directory.Infrastructure.Admin.ListingWrites do
  @moduledoc false

  alias OpenSbc.Directory.Infrastructure.{EditHistoryRecord, OwnerRecord}
  alias OpenSbc.Repo

  @spec history(pos_integer(), String.t(), pos_integer() | nil) :: :ok
  def history(sandbox_id, fields, user_id) do
    Repo.insert!(%EditHistoryRecord{sandbox_id: sandbox_id, fields: fields, user_id: user_id})
    :ok
  end

  @spec grant_owner(pos_integer(), pos_integer(), pos_integer(), DateTime.t()) :: :ok
  def grant_owner(sandbox_id, user_id, actor_id, assigned_at) do
    Repo.insert!(
      %OwnerRecord{
        sandbox_id: sandbox_id,
        user_id: user_id,
        assigned_by_id: actor_id,
        assigned_at: assigned_at,
        active: true,
        publishing_suspended: false
      },
      on_conflict:
        {:replace, [:user_id, :assigned_by_id, :assigned_at, :active, :publishing_suspended]},
      conflict_target: :sandbox_id
    )

    :ok
  end
end
