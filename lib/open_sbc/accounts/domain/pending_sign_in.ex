defmodule OpenSbc.Accounts.Domain.PendingSignIn do
  @moduledoc false

  @lifetime_seconds 300
  @return_path_max_bytes 255

  @enforce_keys [:user_id, :username, :expires_at]
  defstruct [:user_id, :username, :expires_at, :return_to]

  @type t :: %__MODULE__{
          user_id: pos_integer(),
          username: String.t(),
          expires_at: integer(),
          return_to: String.t() | nil
        }

  @spec new(pos_integer(), String.t(), String.t() | nil, integer()) :: t()
  def new(user_id, username, return_to, now_unix) do
    %__MODULE__{
      user_id: user_id,
      username: username,
      return_to: bounded_return_path(return_to),
      expires_at: now_unix + @lifetime_seconds
    }
  end

  @spec expired?(t(), integer()) :: boolean()
  def expired?(%__MODULE__{expires_at: expires_at}, now_unix), do: now_unix >= expires_at

  @spec to_map(t()) :: map()
  def to_map(%__MODULE__{} = pending) do
    %{
      "user_id" => pending.user_id,
      "username" => pending.username,
      "expires_at" => pending.expires_at,
      "return_to" => pending.return_to
    }
  end

  @spec from_map(term()) :: {:ok, t()} | :error
  def from_map(%{"user_id" => user_id, "username" => username, "expires_at" => expires_at} = map)
      when is_integer(user_id) and is_binary(username) and is_integer(expires_at) do
    {:ok,
     %__MODULE__{
       user_id: user_id,
       username: username,
       expires_at: expires_at,
       return_to: bounded_return_path(map["return_to"])
     }}
  end

  def from_map(_value), do: :error

  defp bounded_return_path(path)
       when is_binary(path) and byte_size(path) <= @return_path_max_bytes,
       do: path

  defp bounded_return_path(_path), do: nil
end
