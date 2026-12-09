defmodule OpenSbc.Accounts.Infrastructure.Argon2PasswordHasher do
  @moduledoc false

  @behaviour OpenSbc.Accounts.Application.PasswordHasher

  @impl true
  def hash(password), do: Argon2.hash_pwd_salt(password)

  @impl true
  def verify(password, "$argon2" <> _parameters = stored_hash),
    do: Argon2.verify_pass(password, stored_hash)

  def verify(_password, _stored_hash), do: simulate_verify()

  @impl true
  def simulate_verify, do: Argon2.no_user_verify()
end
