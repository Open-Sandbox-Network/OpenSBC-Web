defmodule OpenSbc.Accounts.Application.PasskeyVerifier do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Passkey

  @type relying_party :: %{challenge: binary(), rp_id: String.t(), origin: String.t()}

  @type attestation :: %{attestation_object: binary(), client_data_json: binary()}

  @type assertion :: %{
          credential_id: String.t(),
          authenticator_data: binary(),
          signature: binary(),
          client_data_json: binary()
        }

  @type verified_credential :: %{
          credential_id: String.t(),
          algorithm: integer(),
          public_key_jwk: String.t(),
          aaguid: String.t() | nil,
          sign_count: non_neg_integer(),
          backed_up: boolean()
        }

  @callback verify_registration(attestation(), relying_party()) ::
              {:ok, verified_credential()} | {:error, reason :: String.t()}
  @callback verify_assertion(assertion(), Passkey.t(), relying_party()) ::
              {:ok, %{sign_count: non_neg_integer()}} | {:error, reason :: String.t()}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
