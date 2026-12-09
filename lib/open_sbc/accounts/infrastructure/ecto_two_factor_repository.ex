defmodule OpenSbc.Accounts.Infrastructure.EctoTwoFactorRepository do
  @moduledoc false

  @behaviour OpenSbc.Accounts.Application.TwoFactorRepository

  import Ecto.Query

  alias Ecto.Changeset
  alias OpenSbc.Accounts.Domain.TotpSetting
  alias OpenSbc.Accounts.Infrastructure.{RecoveryCodeRecord, TotpRecord}
  alias OpenSbc.Repo

  @impl true
  def fetch_totp(user_id) do
    case Repo.get(TotpRecord, user_id) do
      nil ->
        {:error, :not_found}

      record ->
        {:ok,
         %TotpSetting{
           secret: record.secret,
           confirmed: record.confirmed_at != nil,
           last_used_step: record.last_used_step
         }}
    end
  end

  @impl true
  def start_totp_enrolment(user_id, secret) do
    Repo.transact(fn ->
      case Repo.get(TotpRecord, user_id) do
        %TotpRecord{confirmed_at: %DateTime{}} ->
          {:error, :already_enabled}

        nil ->
          {:ok, Repo.insert!(%TotpRecord{user_id: user_id, secret: secret})}

        record ->
          {:ok, record |> Changeset.change(secret: secret, last_used_step: nil) |> Repo.update!()}
      end
    end)
    |> case do
      {:ok, _record} -> :ok
      {:error, :already_enabled} -> {:error, :already_enabled}
    end
  end

  @impl true
  def confirm_totp(user_id, step, recovery_code_digests) do
    Repo.transact(fn ->
      now = now()

      confirmed =
        Repo.update_all(
          from(t in TotpRecord, where: t.user_id == ^user_id and is_nil(t.confirmed_at)),
          set: [confirmed_at: now, last_used_step: step]
        )

      case confirmed do
        {1, _rows} ->
          store_recovery_codes(user_id, recovery_code_digests, now)
          {:ok, :confirmed}

        {_count, _rows} ->
          {:error, :not_found}
      end
    end)
    |> case do
      {:ok, :confirmed} -> :ok
      {:error, :not_found} -> {:error, :not_found}
    end
  end

  @impl true
  def claim_totp_step(user_id, step) do
    query =
      from t in TotpRecord,
        where: t.user_id == ^user_id and (is_nil(t.last_used_step) or t.last_used_step < ^step)

    case Repo.update_all(query, set: [last_used_step: step]) do
      {1, _rows} -> :ok
      {_count, _rows} -> {:error, :replayed}
    end
  end

  @impl true
  def disable(user_id) do
    {:ok, :disabled} =
      Repo.transact(fn ->
        Repo.delete_all(from c in RecoveryCodeRecord, where: c.user_id == ^user_id)
        Repo.delete_all(from t in TotpRecord, where: t.user_id == ^user_id)
        {:ok, :disabled}
      end)

    :ok
  end

  @impl true
  def replace_recovery_codes(user_id, digests) do
    {:ok, :replaced} =
      Repo.transact(fn ->
        store_recovery_codes(user_id, digests, now())
        {:ok, :replaced}
      end)

    :ok
  end

  @impl true
  def use_recovery_code(user_id, digest) do
    query =
      from c in RecoveryCodeRecord,
        where: c.user_id == ^user_id and c.code_hash == ^digest and is_nil(c.used_at)

    case Repo.update_all(query, set: [used_at: now()]) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end

  @impl true
  def count_recovery_codes(user_id) do
    Repo.aggregate(
      from(c in RecoveryCodeRecord, where: c.user_id == ^user_id and is_nil(c.used_at)),
      :count
    )
  end

  defp store_recovery_codes(user_id, digests, now) do
    Repo.delete_all(from c in RecoveryCodeRecord, where: c.user_id == ^user_id)

    Repo.insert_all(
      RecoveryCodeRecord,
      Enum.map(digests, &%{user_id: user_id, code_hash: &1, inserted_at: now})
    )
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
