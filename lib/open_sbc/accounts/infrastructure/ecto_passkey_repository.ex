defmodule OpenSbc.Accounts.Infrastructure.EctoPasskeyRepository do
  @moduledoc false

  @behaviour OpenSbc.Accounts.Application.PasskeyRepository

  import Ecto.Query

  alias Ecto.Changeset
  alias OpenSbc.Accounts.Domain.Passkey
  alias OpenSbc.Accounts.Infrastructure.PasskeyRecord
  alias OpenSbc.Repo

  @impl true
  def list(user_id) do
    from(p in PasskeyRecord, where: p.user_id == ^user_id, order_by: [asc: p.id])
    |> Repo.all()
    |> Enum.map(&to_passkey/1)
  end

  @impl true
  def find_by_credential_id(credential_id) do
    case Repo.one(from p in PasskeyRecord, where: p.credential_id == ^credential_id) do
      nil -> {:error, :not_found}
      record -> {:ok, to_passkey(record)}
    end
  end

  @impl true
  def add(user_id, new_passkey, limit) do
    Repo.transact(fn ->
      count = Repo.aggregate(from(p in PasskeyRecord, where: p.user_id == ^user_id), :count)

      if count >= limit, do: {:error, :limit_reached}, else: insert(user_id, new_passkey)
    end)
  end

  @impl true
  def record_use(passkey_id, sign_count) do
    Repo.update_all(from(p in PasskeyRecord, where: p.id == ^passkey_id),
      set: [
        sign_count: sign_count,
        last_used_at: DateTime.utc_now() |> DateTime.truncate(:second)
      ]
    )

    :ok
  end

  @impl true
  def remove(user_id, passkey_id) do
    case Repo.delete_all(
           from p in PasskeyRecord, where: p.id == ^passkey_id and p.user_id == ^user_id
         ) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end

  @impl true
  def remove_all(user_id) do
    Repo.delete_all(from p in PasskeyRecord, where: p.user_id == ^user_id)
    :ok
  end

  defp insert(user_id, new_passkey) do
    %PasskeyRecord{user_id: user_id}
    |> Changeset.change(
      credential_id: new_passkey.credential_id,
      name: new_passkey.name,
      algorithm: new_passkey.algorithm,
      public_key_jwk: new_passkey.public_key_jwk,
      sign_count: new_passkey.sign_count,
      transports: join_transports(new_passkey.transports),
      aaguid: new_passkey.aaguid,
      backed_up: new_passkey.backed_up
    )
    |> Changeset.unique_constraint(:credential_id)
    |> Repo.insert()
    |> case do
      {:ok, record} -> {:ok, to_passkey(record)}
      {:error, _changeset} -> {:error, :duplicate}
    end
  end

  defp join_transports([]), do: nil
  defp join_transports(transports), do: Enum.join(transports, ",")

  defp to_passkey(%PasskeyRecord{} = record) do
    %Passkey{
      id: record.id,
      user_id: record.user_id,
      credential_id: record.credential_id,
      name: record.name,
      algorithm: record.algorithm,
      public_key_jwk: record.public_key_jwk,
      aaguid: record.aaguid,
      sign_count: record.sign_count,
      transports: Passkey.clean_transports(record.transports),
      backed_up: record.backed_up,
      created_at: record.inserted_at,
      last_used_at: record.last_used_at
    }
  end
end
