defmodule OpenSbc.Records.Infrastructure.Ed25519RecordSigner do
  @moduledoc false

  @behaviour OpenSbc.Records.Application.RecordSigner

  @impl true
  def sign(hash) do
    {public, private} = keys()
    signature = :crypto.sign(:eddsa, :none, hash, [private, :ed25519])
    %{signature: Base.encode64(signature), key_id: key_id(public)}
  end

  @impl true
  def valid?(hash, signature, key_id) when is_binary(signature) and is_binary(key_id) do
    {public, _private} = keys()

    with true <- key_id == key_id(public),
         {:ok, raw} <- Base.decode64(signature) do
      :crypto.verify(:eddsa, :none, hash, raw, [public, :ed25519])
    else
      _invalid -> false
    end
  end

  def valid?(_hash, _signature, _key_id), do: false

  @impl true
  def public_key do
    {public, _private} = keys()
    %{key_id: key_id(public), algorithm: "Ed25519", public_key: Base.encode64(public)}
  end

  defp keys do
    seed = Application.fetch_env!(:open_sbc, :records_signing_key) |> Base.decode64!()
    :crypto.generate_key(:eddsa, :ed25519, seed)
  end

  defp key_id(public),
    do: :crypto.hash(:sha256, public) |> binary_part(0, 8) |> Base.encode16(case: :lower)
end
