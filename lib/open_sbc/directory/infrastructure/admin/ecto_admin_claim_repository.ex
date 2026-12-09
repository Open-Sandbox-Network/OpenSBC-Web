defmodule OpenSbc.Directory.Infrastructure.Admin.EctoAdminClaimRepository do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.Admin.AdminClaimRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Infrastructure.Admin.ListingWrites
  alias OpenSbc.Directory.Infrastructure.{ClaimRecord, OwnerRecord, SandboxRecord}
  alias OpenSbc.Repo

  @impl true
  def list(status, offset, limit) do
    owned =
      from o in OwnerRecord,
        where: o.active,
        group_by: o.user_id,
        select: %{user_id: o.user_id, count: count()}

    from(c in ClaimRecord,
      join: s in SandboxRecord,
      on: s.id == c.sandbox_id,
      join: u in UserRecord,
      on: u.id == c.user_id,
      left_join: r in UserRecord,
      on: r.id == c.reviewed_by_id,
      left_join: oc in subquery(owned),
      on: oc.user_id == c.user_id,
      left_join: so in OwnerRecord,
      on: so.sandbox_id == c.sandbox_id and so.active,
      order_by: [asc: c.inserted_at, asc: c.id],
      offset: ^offset,
      limit: ^limit,
      select: %{
        id: c.id,
        message: c.message,
        status: c.status,
        inserted_at: c.inserted_at,
        reviewed_at: c.reviewed_at,
        reviewer: r.username,
        sandbox: %{id: s.id, slug: s.slug, name: s.name, published: s.published},
        user: %{id: u.id, username: u.username, display_name: u.display_name},
        listing_limit: u.listing_limit,
        owned: coalesce(oc.count, 0),
        has_owner: not is_nil(so.sandbox_id)
      }
    )
    |> filter_status(status)
    |> Repo.all()
  end

  @impl true
  def transaction(function), do: Repo.transact(function, mode: :immediate)

  @impl true
  def claim(id) do
    case Repo.get(ClaimRecord, id) do
      nil ->
        {:error, :not_found}

      claim ->
        {:ok,
         %{
           id: claim.id,
           sandbox_id: claim.sandbox_id,
           user_id: claim.user_id,
           status: claim.status
         }}
    end
  end

  @impl true
  def active_owner?(sandbox_id) do
    Repo.exists?(from o in OwnerRecord, where: o.sandbox_id == ^sandbox_id and o.active)
  end

  @impl true
  def capacity(user_id) do
    limit = Repo.one(from u in UserRecord, where: u.id == ^user_id, select: u.listing_limit)

    owned =
      Repo.aggregate(from(o in OwnerRecord, where: o.user_id == ^user_id and o.active), :count)

    %{listing_limit: limit, owned: owned}
  end

  @impl true
  def grant_ownership(sandbox_id, user_id, actor_id, now),
    do: ListingWrites.grant_owner(sandbox_id, user_id, actor_id, now)

  @impl true
  def mark(claim_id, status, actor_id, now) do
    Repo.update_all(from(c in ClaimRecord, where: c.id == ^claim_id),
      set: [status: status, reviewed_by_id: actor_id, reviewed_at: now]
    )

    :ok
  end

  @impl true
  def reject_other_pending(sandbox_id, except_claim_id, actor_id, now) do
    Repo.update_all(
      from(c in ClaimRecord,
        where: c.sandbox_id == ^sandbox_id and c.id != ^except_claim_id and c.status == "pending"
      ),
      set: [status: "rejected", reviewed_by_id: actor_id, reviewed_at: now]
    )

    :ok
  end

  @impl true
  def record_history(sandbox_id, fields, actor_id),
    do: ListingWrites.history(sandbox_id, fields, actor_id)

  defp filter_status(query, "all"), do: query
  defp filter_status(query, status), do: where(query, [c], c.status == ^status)
end
