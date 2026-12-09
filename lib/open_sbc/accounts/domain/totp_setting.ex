defmodule OpenSbc.Accounts.Domain.TotpSetting do
  @moduledoc false

  @enforce_keys [:secret]
  defstruct [:secret, :last_used_step, confirmed: false]

  @type t :: %__MODULE__{
          secret: String.t(),
          last_used_step: integer() | nil,
          confirmed: boolean()
        }
end
