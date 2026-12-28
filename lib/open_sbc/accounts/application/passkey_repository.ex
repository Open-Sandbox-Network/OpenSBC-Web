defmodule OpenSbc.Accounts.Application.PasskeyRepository do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Passkey

  @type new_passkey :: %{
          credential_id: String.t(),
          name: String.t(),
          algorithm: integer(),
          public_key_jwk: String.t(),
          aaguid: String.t() | nil,
          sign_count: non_neg_integer(),
          transports: [String.t()],
          backed_up: boolean()
        }

  @callback list(user_id :: pos_integer()) :: [Passkey.t()]
  @callback find_by_credential_id(String.t()) :: {:ok, Passkey.t()} | {:error, :not_found}
  @callback add(user_id :: pos_integer(), new_passkey(), limit :: pos_integer()) ::
              {:ok, Passkey.t()} | {:error, :limit_reached | :duplicate}
  @callback record_use(passkey_id :: pos_integer(), sign_count :: non_neg_integer()) :: :ok
  @callback remove(user_id :: pos_integer(), passkey_id :: pos_integer()) ::
              :ok | {:error, :not_found}
  @callback remove_all(user_id :: pos_integer()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
