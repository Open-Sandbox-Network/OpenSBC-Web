defmodule OpenSbc.Accounts.Infrastructure.WaxPasskeyVerifier do
  @moduledoc false

  @behaviour OpenSbc.Accounts.Application.PasskeyVerifier

  alias OpenSbc.Accounts.Domain.Passkey

  @challenge_timeout_seconds 300
  @es256 -7
  @rs256 -257

  @impl true
  def verify_registration(attestation, relying_party) do
    challenge =
      relying_party
      |> challenge_options()
      |> Keyword.put(:attestation, "none")
      |> Keyword.put(:verify_trust_root, false)
      |> Wax.new_registration_challenge()

    with {:ok, {authenticator_data, _attestation_result}} <-
           Wax.register(attestation.attestation_object, attestation.client_data_json, challenge),
         %Wax.AttestedCredentialData{} = credential <- authenticator_data.attested_credential_data,
         {:ok, algorithm, jwk} <- to_jwk(credential.credential_public_key) do
      {:ok,
       %{
         credential_id: Base.url_encode64(credential.credential_id, padding: false),
         algorithm: algorithm,
         public_key_jwk: Jason.encode!(jwk),
         aaguid: format_aaguid(credential.aaguid),
         sign_count: authenticator_data.sign_count,
         backed_up: authenticator_data.flag_credential_backed_up
       }}
    else
      {:error, reason} when is_binary(reason) -> {:error, reason}
      {:error, exception} -> {:error, reason(exception)}
      _missing -> {:error, "credential-missing"}
    end
  rescue
    _malformed -> {:error, "invalid"}
  end

  @impl true
  def verify_assertion(assertion, %Passkey{} = passkey, relying_party) do
    challenge = relying_party |> challenge_options() |> Wax.new_authentication_challenge()

    with {:ok, cose_key} <- from_jwk(passkey.public_key_jwk, passkey.algorithm),
         {:ok, authenticator_data} <-
           Wax.authenticate(
             assertion.credential_id,
             assertion.authenticator_data,
             assertion.signature,
             assertion.client_data_json,
             challenge,
             [{assertion.credential_id, cose_key}]
           ) do
      {:ok, %{sign_count: authenticator_data.sign_count}}
    else
      {:error, reason} when is_binary(reason) -> {:error, reason}
      {:error, exception} -> {:error, reason(exception)}
    end
  rescue
    _malformed -> {:error, "invalid"}
  end

  defp challenge_options(relying_party) do
    [
      bytes: relying_party.challenge,
      origin: relying_party.origin,
      rp_id: relying_party.rp_id,
      user_verification: "preferred",
      allowed_cose_algs: Passkey.allowed_algorithms(),
      timeout: @challenge_timeout_seconds
    ]
  end

  defp to_jwk(%{1 => 2, 3 => @es256, -1 => 1, -2 => x, -3 => y})
       when byte_size(x) == 32 and byte_size(y) == 32 do
    {:ok, @es256, %{"kty" => "EC", "crv" => "P-256", "x" => encode(x), "y" => encode(y)}}
  end

  defp to_jwk(%{1 => 3, 3 => @rs256, -1 => modulus, -2 => exponent})
       when is_binary(modulus) and is_binary(exponent) do
    {:ok, @rs256, %{"kty" => "RSA", "n" => encode(modulus), "e" => encode(exponent)}}
  end

  defp to_jwk(_cose_key), do: {:error, "cose-algorithm-unsupported"}

  defp from_jwk(json, algorithm) do
    case Jason.decode(json) do
      {:ok, %{"kty" => "EC", "crv" => "P-256", "x" => x, "y" => y}} ->
        with {:ok, x} <- decode(x), {:ok, y} <- decode(y) do
          {:ok, %{1 => 2, 3 => @es256, -1 => 1, -2 => x, -3 => y}}
        end

      {:ok, %{"kty" => "RSA", "n" => modulus, "e" => exponent}} ->
        with {:ok, modulus} <- decode(modulus), {:ok, exponent} <- decode(exponent) do
          {:ok, %{1 => 3, 3 => algorithm, -1 => modulus, -2 => exponent}}
        end

      _unreadable ->
        {:error, "stored-key-invalid"}
    end
  end

  defp encode(bytes), do: Base.url_encode64(bytes, padding: false)

  defp decode(value) when is_binary(value) do
    case value |> String.trim_trailing("=") |> Base.url_decode64(padding: false) do
      {:ok, bytes} -> {:ok, bytes}
      :error -> {:error, "stored-key-invalid"}
    end
  end

  defp decode(_value), do: {:error, "stored-key-invalid"}

  defp format_aaguid(
         <<a::binary-size(4), b::binary-size(2), c::binary-size(2), d::binary-size(2),
           e::binary-size(6)>>
       ) do
    Enum.map_join([a, b, c, d, e], "-", &Base.encode16(&1, case: :lower))
  end

  defp format_aaguid(_aaguid), do: nil

  defp reason(%Wax.ExpiredChallengeError{}), do: "expired"
  defp reason(%Wax.InvalidSignatureError{}), do: "signature-invalid"
  defp reason(%Wax.CoseAlgNotAllowedError{}), do: "cose-algorithm-unsupported"
  defp reason(%Wax.UnsupportedSignatureAlgorithmError{}), do: "cose-algorithm-unsupported"
  defp reason(%Wax.InvalidCBORError{}), do: "cbor-invalid"
  defp reason(%Wax.InvalidAuthenticatorDataError{}), do: "authdata-invalid"
  defp reason(%Wax.AttestationVerificationError{}), do: "attestation-invalid"
  defp reason(%Wax.UnsupportedAttestationFormatError{}), do: "attestation-invalid"
  defp reason(%Wax.UntrustedAttestationTypeError{}), do: "attestation-invalid"
  defp reason(%Wax.InvalidClientDataError{reason: reason}), do: client_data_reason(reason)
  defp reason(_error), do: "invalid"

  defp client_data_reason(:origin_mismatch), do: "origin-mismatch"
  defp client_data_reason(:rp_id_mismatch), do: "rp-id-mismatch"
  defp client_data_reason(:flag_user_present_not_set), do: "user-not-present"
  defp client_data_reason(:user_not_verified), do: "user-not-verified"
  defp client_data_reason(:challenge_mismatch), do: "challenge-mismatch"
  defp client_data_reason(:create_type_expected), do: "client-data-type"
  defp client_data_reason(:get_type_expected), do: "client-data-type"
  defp client_data_reason(:credential_id_mismatch), do: "credential-missing"
  defp client_data_reason(_reason), do: "client-data-invalid"
end
