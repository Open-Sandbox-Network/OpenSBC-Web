defmodule OpenSbc.Accounts.Domain.AuthEvent do
  @moduledoc false

  @enforce_keys [:event, :outcome]
  defstruct [:event, :outcome, :reason, :user_id, :username, :ip, :user_agent]

  @type outcome :: :success | :failure

  @type t :: %__MODULE__{
          event: String.t(),
          outcome: outcome(),
          reason: String.t() | nil,
          user_id: pos_integer() | nil,
          username: String.t() | nil,
          ip: String.t() | nil,
          user_agent: String.t() | nil
        }
end
