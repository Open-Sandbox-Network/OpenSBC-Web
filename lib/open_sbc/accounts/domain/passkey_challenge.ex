defmodule OpenSbc.Accounts.Domain.PasskeyChallenge do
  @moduledoc false

  @lifetime_seconds 300

  @enforce_keys [:bytes, :purpose, :issued_at]
  defstruct [:bytes, :purpose, :user_id, :issued_at]

  @type purpose :: :register | :sign_in | :confirm

  @type t :: %__MODULE__{
          bytes: binary(),
          purpose: purpose(),
          user_id: pos_integer() | nil,
          issued_at: integer()
        }

  @spec new(binary(), purpose(), pos_integer() | nil, integer()) :: t()
  def new(bytes, purpose, user_id, now_unix) do
    %__MODULE__{bytes: bytes, purpose: purpose, user_id: user_id, issued_at: now_unix}
  end

  @spec usable?(t() | nil, purpose(), pos_integer() | nil, integer()) :: boolean()
  def usable?(%__MODULE__{} = challenge, purpose, user_id, now_unix) do
    challenge.purpose == purpose and challenge.user_id == user_id and
      now_unix >= challenge.issued_at and now_unix - challenge.issued_at < @lifetime_seconds
  end

  def usable?(nil, _purpose, _user_id, _now_unix), do: false

  @spec encoded(t()) :: String.t()
  def encoded(%__MODULE__{bytes: bytes}), do: Base.url_encode64(bytes, padding: false)

  @spec to_map(t()) :: map()
  def to_map(%__MODULE__{} = challenge) do
    %{
      "bytes" => encoded(challenge),
      "purpose" => Atom.to_string(challenge.purpose),
      "user_id" => challenge.user_id,
      "issued_at" => challenge.issued_at
    }
  end

  @spec from_map(term()) :: {:ok, t()} | :error
  def from_map(%{"bytes" => bytes, "purpose" => purpose, "issued_at" => issued_at} = map)
      when is_binary(bytes) and is_integer(issued_at) do
    with {:ok, purpose} <- purpose_from_string(purpose),
         {:ok, decoded} <- Base.url_decode64(bytes, padding: false) do
      {:ok, new(decoded, purpose, user_id(map["user_id"]), issued_at)}
    end
  end

  def from_map(_value), do: :error

  defp purpose_from_string("register"), do: {:ok, :register}
  defp purpose_from_string("sign_in"), do: {:ok, :sign_in}
  defp purpose_from_string("confirm"), do: {:ok, :confirm}
  defp purpose_from_string(_purpose), do: :error

  defp user_id(id) when is_integer(id), do: id
  defp user_id(_id), do: nil
end
