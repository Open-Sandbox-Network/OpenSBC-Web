defmodule OpenSbc.Records.Application.RecordSigner do
  @moduledoc false

  @type public_key :: %{key_id: String.t(), algorithm: String.t(), public_key: String.t()}

  @callback sign(hash :: String.t()) :: %{signature: String.t(), key_id: String.t()}
  @callback valid?(hash :: String.t(), signature :: String.t() | nil, key_id :: String.t() | nil) ::
              boolean()
  @callback public_key() :: public_key()

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
