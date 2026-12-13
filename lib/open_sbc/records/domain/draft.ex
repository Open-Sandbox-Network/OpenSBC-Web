defmodule OpenSbc.Records.Domain.Draft do
  @moduledoc false

  @lifetime_seconds 1_800

  @enforce_keys [:token_digest, :user_id, :sandbox_id, :action, :content, :expires_at]
  defstruct [:token_digest, :user_id, :sandbox_id, :action, :content, :expires_at]

  @type action :: :entry | :suggestion | :transfer_start | :transfer_accept | :delete
  @type t :: %__MODULE__{
          token_digest: String.t(),
          user_id: pos_integer(),
          sandbox_id: pos_integer(),
          action: action(),
          content: map(),
          expires_at: DateTime.t()
        }

  @spec new(pos_integer(), pos_integer(), action(), map(), DateTime.t()) :: {String.t(), t()}
  def new(user_id, sandbox_id, action, content, %DateTime{} = now) do
    token = :crypto.strong_rand_bytes(24) |> Base.url_encode64(padding: false)

    {token,
     %__MODULE__{
       token_digest: digest(token),
       user_id: user_id,
       sandbox_id: sandbox_id,
       action: action,
       content: content,
       expires_at: DateTime.add(now, @lifetime_seconds, :second)
     }}
  end

  @spec digest(String.t()) :: String.t()
  def digest(token), do: :crypto.hash(:sha256, token) |> Base.encode16(case: :lower)

  @spec usable?(t(), pos_integer(), DateTime.t()) :: boolean()
  def usable?(%__MODULE__{} = draft, user_id, now),
    do: draft.user_id == user_id and DateTime.compare(now, draft.expires_at) == :lt
end
