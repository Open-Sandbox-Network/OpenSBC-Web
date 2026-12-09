defmodule OpenSbc.Profiles.Domain.DiscordLinkAttempt do
  @moduledoc false

  @lifetime_seconds 10 * 60
  @authorise_url "https://discord.com/oauth2/authorize"

  @enforce_keys [:state, :user_id, :expires_at]
  defstruct [:state, :user_id, :expires_at]

  @type t :: %__MODULE__{
          state: String.t(),
          user_id: pos_integer(),
          expires_at: DateTime.t()
        }

  @spec new(String.t(), pos_integer(), DateTime.t()) :: t()
  def new(state, user_id, now) do
    %__MODULE__{
      state: state,
      user_id: user_id,
      expires_at: DateTime.add(now, @lifetime_seconds, :second)
    }
  end

  @spec accepts?(t() | nil, String.t(), pos_integer(), DateTime.t()) :: boolean()
  def accepts?(%__MODULE__{} = attempt, returned_state, user_id, now)
      when is_binary(returned_state) do
    attempt.user_id == user_id and DateTime.compare(now, attempt.expires_at) == :lt and
      same_state?(attempt.state, returned_state)
  end

  def accepts?(_attempt, _returned_state, _user_id, _now), do: false

  @spec authorise_url(String.t(), String.t(), String.t()) :: String.t()
  def authorise_url(client_id, redirect_uri, state) do
    query =
      URI.encode_query([
        {"client_id", client_id},
        {"redirect_uri", redirect_uri},
        {"response_type", "code"},
        {"scope", "identify"},
        {"state", state},
        {"prompt", "consent"}
      ])

    @authorise_url <> "?" <> query
  end

  defp same_state?(expected, given) do
    :crypto.hash_equals(:crypto.hash(:sha256, expected), :crypto.hash(:sha256, given))
  end
end
