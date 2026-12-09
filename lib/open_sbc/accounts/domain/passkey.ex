defmodule OpenSbc.Accounts.Domain.Passkey do
  @moduledoc false

  @max_per_user 10
  @max_name_length 64
  @max_transports 8
  @allowed_algorithms [-7, -257]
  @known_transports ~w(usb nfc ble smart-card hybrid internal cable)
  @handle_prefix "opensbc-uid:"
  @field_limits %{
    credential_id: 600,
    client_data_json: 8_192,
    authenticator_data: 4_096,
    signature: 2_048,
    user_handle: 256,
    attestation_object: 32_768
  }

  defstruct [
    :id,
    :user_id,
    :credential_id,
    :name,
    :algorithm,
    :public_key_jwk,
    :aaguid,
    :created_at,
    :last_used_at,
    sign_count: 0,
    transports: [],
    backed_up: false
  ]

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          user_id: pos_integer() | nil,
          credential_id: String.t() | nil,
          name: String.t() | nil,
          algorithm: integer() | nil,
          public_key_jwk: String.t() | nil,
          aaguid: String.t() | nil,
          created_at: DateTime.t() | nil,
          last_used_at: DateTime.t() | nil,
          sign_count: non_neg_integer(),
          transports: [String.t()],
          backed_up: boolean()
        }

  @type field ::
          :credential_id
          | :client_data_json
          | :authenticator_data
          | :signature
          | :user_handle
          | :attestation_object

  @spec max_per_user() :: pos_integer()
  def max_per_user, do: @max_per_user

  @spec allowed_algorithms() :: [integer()]
  def allowed_algorithms, do: @allowed_algorithms

  @spec user_handle(pos_integer()) :: String.t()
  def user_handle(user_id), do: @handle_prefix <> Integer.to_string(user_id)

  @spec handle_belongs_to?(binary() | nil, pos_integer()) :: boolean()
  def handle_belongs_to?(nil, _user_id), do: true
  def handle_belongs_to?(handle, user_id), do: handle == user_handle(user_id)

  @spec counter_regressed?(non_neg_integer(), non_neg_integer()) :: boolean()
  def counter_regressed?(stored, received), do: stored > 0 and received > 0 and received <= stored

  @spec decode_field(term(), field()) :: {:ok, binary()} | :error
  def decode_field(value, field) when is_binary(value) and value != "" do
    if byte_size(value) <= Map.fetch!(@field_limits, field),
      do: value |> String.trim_trailing("=") |> Base.url_decode64(padding: false),
      else: :error
  end

  def decode_field(_value, _field), do: :error

  @spec credential_id_within_limit?(String.t()) :: boolean()
  def credential_id_within_limit?(credential_id),
    do: byte_size(credential_id) <= @field_limits.credential_id

  @spec clean_name(term(), Date.t()) :: String.t()
  def clean_name(value, today) do
    case single_line(value) do
      "" -> "Passkey " <> Date.to_iso8601(today)
      name -> name
    end
  end

  @spec clean_transports(term()) :: [String.t()]
  def clean_transports(value) when is_binary(value),
    do: value |> String.split(",", trim: true) |> clean_transports()

  def clean_transports(values) when is_list(values) do
    values
    |> Enum.filter(&(&1 in @known_transports))
    |> Enum.uniq()
    |> Enum.take(@max_transports)
  end

  def clean_transports(_value), do: []

  defp single_line(value) when is_binary(value) do
    if String.valid?(value) do
      value
      |> :unicode.characters_to_nfc_binary()
      |> String.replace(~r/[\p{Cc}\p{Cf}]/u, " ")
      |> String.replace(~r/\s+/u, " ")
      |> String.trim()
      |> String.slice(0, @max_name_length)
    else
      ""
    end
  end

  defp single_line(_value), do: ""
end
