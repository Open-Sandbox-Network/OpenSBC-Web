defmodule OpenSbc.Directory.Infrastructure.Listings.EctoClaimRepository do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.Listings.ClaimRepository

  import Ecto.Query

  alias OpenSbc.Directory.Domain.Listings.Claim
  alias OpenSbc.Directory.Infrastructure.{ClaimRecord, OwnerRecord, SandboxRecord}
  alias OpenSbc.Repo

  @impl true
  def recent_for_user(user_id, limit) do
    Repo.all(
      from c in ClaimRecord,
        join: s in SandboxRecord,
        on: s.id == c.sandbox_id,
        where: c.user_id == ^user_id,
        order_by: [desc: c.inserted_at, desc: c.id],
        limit: ^limit,
        select: %{
          id: c.id,
          sandbox_slug: s.slug,
          sandbox_name: s.name,
          message: c.message,
          status: c.status,
          submitted_at: c.inserted_at,
          reviewed_at: c.reviewed_at
        }
    )
    |> Enum.map(fn row ->
      struct!(Claim, %{row | status: Claim.status_from_string(row.status)})
    end)
  end

  @impl true
  def facts(user_id, sandbox_id) do
    %{
      has_active_owner:
        Repo.exists?(from o in OwnerRecord, where: o.sandbox_id == ^sandbox_id and o.active),
      pending:
        Repo.exists?(
          from c in ClaimRecord,
            where: c.user_id == ^user_id and c.sandbox_id == ^sandbox_id and c.status == "pending"
        ),
      owned_count:
        Repo.aggregate(from(o in OwnerRecord, where: o.user_id == ^user_id and o.active), :count)
    }
  end

  @impl true
  def create(%{sandbox_id: sandbox_id, user_id: user_id, message: message}, decide) do
    Repo.transact(
      fn ->
        case decide.(facts(user_id, sandbox_id)) do
          nil ->
            claim =
              Repo.insert!(%ClaimRecord{
                sandbox_id: sandbox_id,
                user_id: user_id,
                message: message,
                status: "pending"
              })

            {:ok, claim.id}

          block ->
            {:error, {:blocked, block}}
        end
      end,
      mode: :immediate
    )
  end
end
