defmodule OpenSbc.Accounts.Domain.Viewer do
  @moduledoc false

  @enforce_keys [:id, :username, :role]
  defstruct [
    :id,
    :username,
    :display_name,
    :role,
    :avatar_file,
    :email,
    suggestions_banned: false,
    listing_limit: nil
  ]

  @type role :: :user | :support_agent | :admin | :owner

  @type t :: %__MODULE__{
          id: pos_integer(),
          username: String.t(),
          display_name: String.t() | nil,
          role: role(),
          avatar_file: String.t() | nil,
          email: String.t() | nil,
          suggestions_banned: boolean(),
          listing_limit: non_neg_integer() | nil
        }

  @spec staff?(t() | nil) :: boolean()
  def staff?(%__MODULE__{role: role}), do: role in [:admin, :owner]
  def staff?(nil), do: false

  @spec support?(t() | nil) :: boolean()
  def support?(%__MODULE__{role: role}), do: role in [:support_agent, :admin, :owner]
  def support?(_viewer), do: false

  @spec owner?(t() | nil) :: boolean()
  def owner?(%__MODULE__{role: :owner}), do: true
  def owner?(_viewer), do: false

  @spec name(t()) :: String.t()
  def name(%__MODULE__{display_name: name}) when is_binary(name) and name != "", do: name
  def name(%__MODULE__{username: username}), do: username

  @spec needs_email?(t()) :: boolean()
  def needs_email?(%__MODULE__{email: nil}), do: true
  def needs_email?(_viewer), do: false

  @spec role_from_string(String.t()) :: role()
  def role_from_string("owner"), do: :owner
  def role_from_string("admin"), do: :admin
  def role_from_string("support_agent"), do: :support_agent
  def role_from_string(_role), do: :user
end
