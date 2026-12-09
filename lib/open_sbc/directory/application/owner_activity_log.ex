defmodule OpenSbc.Directory.Application.OwnerActivityLog do
  @moduledoc false

  @type entry :: %{
          user_id: pos_integer(),
          sandbox_id: pos_integer(),
          action: String.t(),
          target_type: String.t(),
          target_id: integer() | nil,
          details: String.t() | nil
        }

  @callback append(entry()) :: :ok
  @callback recent(sandbox_id :: pos_integer(), limit :: pos_integer()) :: [map()]

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
