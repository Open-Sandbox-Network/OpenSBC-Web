defmodule OpenSbc.Accounts.Domain.SecurityOverview do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Passkey

  defstruct [
    :email,
    :pending_email,
    email_verified: false,
    two_factor: :off,
    recovery_codes_left: 0,
    passkeys: [],
    passkey_limit: 10,
    can_delete: true
  ]

  @type t :: %__MODULE__{
          email: String.t() | nil,
          pending_email: String.t() | nil,
          email_verified: boolean(),
          two_factor: :off | :pending | :on,
          recovery_codes_left: non_neg_integer(),
          passkeys: [Passkey.t()],
          passkey_limit: pos_integer(),
          can_delete: boolean()
        }

  @spec room_for_passkey?(t()) :: boolean()
  def room_for_passkey?(%__MODULE__{passkeys: passkeys, passkey_limit: limit}),
    do: length(passkeys) < limit
end
