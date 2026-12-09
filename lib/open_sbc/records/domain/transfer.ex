defmodule OpenSbc.Records.Domain.Transfer do
  @moduledoc false

  alias OpenSbc.Input.Domain.Text

  @lifetime_seconds 7 * 86_400
  @message_limit 2_000

  @enforce_keys [:sandbox_id, :from_user_id, :to_user_id, :expires_at]
  defstruct [
    :id,
    :sandbox_id,
    :sandbox_slug,
    :sandbox_name,
    :from_user_id,
    :from_username,
    :to_user_id,
    :to_username,
    :message,
    :expires_at,
    :inserted_at,
    status: :pending
  ]

  @type status :: :pending | :accepted | :declined | :cancelled

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          sandbox_id: pos_integer(),
          sandbox_slug: String.t() | nil,
          sandbox_name: String.t() | nil,
          from_user_id: pos_integer(),
          from_username: String.t() | nil,
          to_user_id: pos_integer(),
          to_username: String.t() | nil,
          message: String.t() | nil,
          expires_at: DateTime.t(),
          inserted_at: DateTime.t() | nil,
          status: status()
        }

  @spec expires_at(DateTime.t()) :: DateTime.t()
  def expires_at(now),
    do: now |> DateTime.add(@lifetime_seconds, :second) |> DateTime.truncate(:second)

  @spec open?(t(), DateTime.t()) :: boolean()
  def open?(%__MODULE__{status: :pending, expires_at: expires_at}, now),
    do: DateTime.compare(now, expires_at) == :lt

  def open?(%__MODULE__{}, _now), do: false

  @spec validate_request(map()) ::
          {:ok, %{username: String.t(), message: String.t() | nil}}
          | {:error, {:invalid, [{atom(), String.t()}]}}
  def validate_request(params) do
    username = params["username"] |> Text.line() |> String.trim_leading("@")
    message = Text.text(params["message"])

    errors =
      [
        username: if(username == "", do: "Enter the username of the new owner."),
        message:
          if(Text.too_long?(message, @message_limit), do: Text.too_long_message(@message_limit))
      ]
      |> Enum.reject(fn {_field, error} -> is_nil(error) end)

    if errors == [],
      do: {:ok, %{username: username, message: Text.blank_to_nil(message)}},
      else: {:error, {:invalid, errors}}
  end

  @spec entry_title(t()) :: String.t()
  def entry_title(%__MODULE__{} = transfer),
    do: "Ownership transferred from @#{transfer.from_username} to @#{transfer.to_username}"
end
