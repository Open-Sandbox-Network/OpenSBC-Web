defmodule OpenSbc.Profiles.Domain.DiscordIdentity do
  @moduledoc false

  alias OpenSbc.Profiles.Domain.FormText

  @name_max 64

  @enforce_keys [:id, :username]
  defstruct [:id, :username, :global_name]

  @type t :: %__MODULE__{id: String.t(), username: String.t(), global_name: String.t() | nil}

  @spec from_profile(term()) :: {:ok, t()} | {:error, :unexpected_profile}
  def from_profile(%{"id" => id, "username" => username} = profile)
      when is_binary(id) and is_binary(username) do
    with true <- Regex.match?(~r/\A[0-9]{1,32}\z/, id),
         {:ok, username} <- name(username, true),
         {:ok, global_name} <- name(Map.get(profile, "global_name"), false) do
      {:ok,
       %__MODULE__{id: id, username: username, global_name: FormText.blank_to_nil(global_name)}}
    else
      _failure -> {:error, :unexpected_profile}
    end
  end

  def from_profile(_profile), do: {:error, :unexpected_profile}

  @spec display_name(t() | %{discord_global_name: String.t() | nil, discord_username: String.t()}) ::
          String.t()
  def display_name(%__MODULE__{global_name: global_name}) when is_binary(global_name),
    do: global_name

  def display_name(%__MODULE__{username: username}), do: username

  def display_name(%{discord_global_name: global_name}) when is_binary(global_name),
    do: global_name

  def display_name(%{discord_username: username}), do: username

  defp name(value, required) do
    FormText.check(value, :line, max: @name_max, label: "the Discord name", required: required)
  end
end
