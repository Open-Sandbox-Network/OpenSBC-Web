defmodule OpenSbc.Verification.Infrastructure.Admin.EctoAdminVerificationRepository do
  @moduledoc false

  @behaviour OpenSbc.Verification.Application.Admin.AdminVerificationRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Repo
  alias OpenSbc.Verification.Infrastructure.VerificationRecord

  @impl true
  def list do
    Repo.all(
      from v in VerificationRecord,
        join: s in SandboxRecord,
        on: s.id == v.sandbox_id,
        left_join: r in UserRecord,
        on: r.id == v.revoked_by_id,
        order_by: [
          asc:
            fragment(
              "CASE ? WHEN 'verified' THEN 0 WHEN 'lapsed' THEN 1 WHEN 'pending' THEN 2 ELSE 3 END",
              v.status
            ),
          asc: s.name,
          asc: s.id
        ],
        select: %{
          sandbox_id: v.sandbox_id,
          sandbox_name: s.name,
          sandbox_slug: s.slug,
          website_url: s.website_url,
          domain: v.domain,
          status: v.status,
          method: v.method,
          verified_at: v.verified_at,
          last_checked_at: v.last_checked_at,
          failure_count: v.failure_count,
          last_error: v.last_error,
          revoked_by: r.username,
          revoked_at: v.revoked_at
        }
    )
  end

  @impl true
  def revoke(sandbox_id, actor_id, now) do
    token = 16 |> :crypto.strong_rand_bytes() |> Base.encode16(case: :lower)

    query = from v in VerificationRecord, where: v.sandbox_id == ^sandbox_id

    changes = [
      status: "revoked",
      method: nil,
      token: token,
      verified_at: nil,
      failure_count: 0,
      revoked_by_id: actor_id,
      revoked_at: now,
      updated_at: now
    ]

    case Repo.update_all(query, set: changes) do
      {0, _rows} ->
        {:error, :not_found}

      {_count, _rows} ->
        {:ok, Repo.one!(from s in SandboxRecord, where: s.id == ^sandbox_id, select: s.name)}
    end
  end
end
