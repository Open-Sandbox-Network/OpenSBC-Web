defmodule OpenSbc.Accounts.Domain.Account do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer

  @enforce_keys [:id, :username, :password_hash, :role]
  defstruct [:id, :username, :password_hash, :role, :display_name, :email, :email_verified_at]

  @type t :: %__MODULE__{
          id: pos_integer(),
          username: String.t(),
          password_hash: String.t(),
          role: Viewer.role(),
          display_name: String.t() | nil,
          email: String.t() | nil,
          email_verified_at: DateTime.t() | nil
        }

  @spec email_verified?(t()) :: boolean()
  def email_verified?(%__MODULE__{email: email, email_verified_at: verified_at}),
    do: is_binary(email) and verified_at != nil

  @spec owner?(t()) :: boolean()
  def owner?(%__MODULE__{role: role}), do: role == :owner
end
