defmodule OpenSbc.Directory.Application.RecordOwnerActivity do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.OwnerActivityLog

  @spec call(Viewer.t(), pos_integer(), String.t(), String.t(), integer() | nil, String.t() | nil) ::
          :ok
  def call(%Viewer{} = actor, sandbox_id, action, target_type, target_id \\ nil, details \\ nil) do
    OwnerActivityLog.impl().append(%{
      user_id: actor.id,
      sandbox_id: sandbox_id,
      action: action,
      target_type: target_type,
      target_id: target_id,
      details: details && String.slice(details, 0, 500)
    })
  end
end
