defmodule OpenSbc.Profiles.Infrastructure.EctoVouchRepository do
  @moduledoc false

  @behaviour OpenSbc.Profiles.Application.VouchRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Profiles.Infrastructure.VouchRecord
  alias OpenSbc.Repo

  @impl true
  def count(vouched_id) do
    Repo.aggregate(from(v in VouchRecord, where: v.vouched_id == ^vouched_id), :count)
  end

  @impl true
  def vouchers(vouched_id, limit) do
    Repo.all(
      from v in VouchRecord,
        join: u in UserRecord,
        on: u.id == v.voucher_id,
        left_join: avatar in MediaRecord,
        on: avatar.id == u.avatar_media_id,
        where: v.vouched_id == ^vouched_id,
        order_by: [desc: v.inserted_at, desc: v.voucher_id],
        limit: ^limit,
        select: %{
          username: u.username,
          display_name: u.display_name,
          avatar_file: coalesce(avatar.display_file, avatar.original_file),
          vouched_at: v.inserted_at
        }
    )
  end

  @impl true
  def exists?(voucher_id, vouched_id) do
    Repo.exists?(
      from v in VouchRecord, where: v.voucher_id == ^voucher_id and v.vouched_id == ^vouched_id
    )
  end

  @impl true
  def given_since(voucher_id, since) do
    Repo.aggregate(
      from(v in VouchRecord, where: v.voucher_id == ^voucher_id and v.inserted_at > ^since),
      :count
    )
  end

  @impl true
  def add(voucher_id, vouched_id) do
    {:ok, _vouch} =
      Repo.insert(%VouchRecord{voucher_id: voucher_id, vouched_id: vouched_id},
        on_conflict: :nothing,
        conflict_target: [:voucher_id, :vouched_id]
      )

    :ok
  end

  @impl true
  def remove(voucher_id, vouched_id) do
    Repo.delete_all(
      from v in VouchRecord, where: v.voucher_id == ^voucher_id and v.vouched_id == ^vouched_id
    )

    :ok
  end
end
