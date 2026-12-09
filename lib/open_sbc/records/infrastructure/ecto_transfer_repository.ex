defmodule OpenSbc.Records.Infrastructure.EctoTransferRepository do
  @moduledoc false

  @behaviour OpenSbc.Records.Application.TransferRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Records.Domain.Transfer
  alias OpenSbc.Records.Infrastructure.RecordTransferRecord
  alias OpenSbc.Repo

  @statuses %{
    "pending" => :pending,
    "accepted" => :accepted,
    "declined" => :declined,
    "cancelled" => :cancelled
  }

  @impl true
  def user_by_username(username) do
    from(u in UserRecord,
      where: fragment("lower(?)", u.username) == ^String.downcase(username),
      select: %{id: u.id, username: u.username}
    )
    |> Repo.one()
  end

  @impl true
  def usernames([]), do: %{}

  def usernames(user_ids) do
    from(u in UserRecord, where: u.id in ^user_ids, select: {u.id, u.username})
    |> Repo.all()
    |> Map.new()
  end

  @impl true
  def create(%Transfer{} = transfer, %DateTime{} = now) do
    now = DateTime.truncate(now, :second)
    expire_lapsed(transfer.sandbox_id, now)

    %RecordTransferRecord{
      sandbox_id: transfer.sandbox_id,
      from_user_id: transfer.from_user_id,
      to_user_id: transfer.to_user_id,
      message: transfer.message,
      expires_at: transfer.expires_at,
      inserted_at: now
    }
    |> Ecto.Changeset.change()
    |> Ecto.Changeset.unique_constraint(:sandbox_id, name: :record_transfers_one_pending)
    |> Repo.insert()
    |> case do
      {:ok, record} -> {:ok, %{transfer | id: record.id, inserted_at: record.inserted_at}}
      {:error, _changeset} -> {:error, :already_pending}
    end
  end

  @impl true
  def get(id) when is_integer(id) and id > 0 do
    base() |> where([transfer: t], t.id == ^id) |> Repo.one() |> then(&(&1 && to_transfer(&1)))
  end

  def get(id) when is_binary(id) do
    case Integer.parse(id) do
      {parsed, ""} -> get(parsed)
      _invalid -> nil
    end
  end

  def get(_id), do: nil

  @impl true
  def open_for_sandbox(sandbox_id, %DateTime{} = now) do
    base()
    |> where(
      [transfer: t],
      t.sandbox_id == ^sandbox_id and t.status == "pending" and t.expires_at > ^now
    )
    |> Repo.one()
    |> then(&(&1 && to_transfer(&1)))
  end

  @impl true
  def incoming(user_id, %DateTime{} = now) do
    base()
    |> where(
      [transfer: t],
      t.to_user_id == ^user_id and t.status == "pending" and t.expires_at > ^now
    )
    |> order_by([transfer: t], asc: t.inserted_at)
    |> Repo.all()
    |> Enum.map(&to_transfer/1)
  end

  @impl true
  def resolve(id, status, %DateTime{} = now) do
    from(t in RecordTransferRecord, where: t.id == ^id and t.status == "pending")
    |> Repo.update_all(
      set: [status: Atom.to_string(status), resolved_at: DateTime.truncate(now, :second)]
    )

    :ok
  end

  defp expire_lapsed(sandbox_id, now) do
    from(t in RecordTransferRecord,
      where: t.sandbox_id == ^sandbox_id and t.status == "pending" and t.expires_at <= ^now
    )
    |> Repo.update_all(set: [status: "cancelled", resolved_at: now])
  end

  defp base do
    from t in RecordTransferRecord,
      as: :transfer,
      join: s in SandboxRecord,
      on: s.id == t.sandbox_id,
      join: from_user in UserRecord,
      on: from_user.id == t.from_user_id,
      join: to_user in UserRecord,
      on: to_user.id == t.to_user_id,
      select: {t, s.slug, s.name, from_user.username, to_user.username}
  end

  defp to_transfer({record, slug, name, from_username, to_username}) do
    %Transfer{
      id: record.id,
      sandbox_id: record.sandbox_id,
      sandbox_slug: slug,
      sandbox_name: name,
      from_user_id: record.from_user_id,
      from_username: from_username,
      to_user_id: record.to_user_id,
      to_username: to_username,
      message: record.message,
      expires_at: record.expires_at,
      inserted_at: record.inserted_at,
      status: Map.fetch!(@statuses, record.status)
    }
  end
end
