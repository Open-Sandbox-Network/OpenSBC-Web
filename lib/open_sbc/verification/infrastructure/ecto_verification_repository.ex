defmodule OpenSbc.Verification.Infrastructure.EctoVerificationRepository do
  @moduledoc false

  @behaviour OpenSbc.Verification.Application.VerificationRepository

  import Ecto.Query

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Repo
  alias OpenSbc.Verification.Domain.Verification
  alias OpenSbc.Verification.Infrastructure.VerificationRecord

  @impl true
  def fetch(sandbox_id) do
    case Repo.get(VerificationRecord, sandbox_id) do
      nil -> {:error, :not_found}
      record -> {:ok, to_domain(record)}
    end
  end

  @impl true
  def ensure(sandbox_id, domain) do
    case fetch(sandbox_id) do
      {:ok, verification} ->
        {:ok, verification}

      {:error, :not_found} ->
        Repo.insert!(
          %VerificationRecord{
            sandbox_id: sandbox_id,
            domain: domain,
            token: new_token(),
            status: "pending",
            failure_count: 0
          },
          on_conflict: :nothing,
          conflict_target: :sandbox_id
        )

        fetch(sandbox_id)
    end
  end

  @impl true
  def save(%Verification{} = verification) do
    Repo.update_all(
      from(v in VerificationRecord, where: v.sandbox_id == ^verification.sandbox_id),
      set: [
        domain: verification.domain,
        method: verification.method && Atom.to_string(verification.method),
        status: Atom.to_string(verification.status),
        verified_at: verification.verified_at,
        last_checked_at: verification.last_checked_at,
        failure_count: verification.failure_count,
        last_error: verification.last_error,
        updated_at: now()
      ]
    )

    :ok
  end

  @impl true
  def due_for_recheck(checked_before, limit) do
    Repo.all(
      from v in VerificationRecord,
        join: s in SandboxRecord,
        on: s.id == v.sandbox_id,
        where:
          v.status == "verified" and
            (is_nil(v.last_checked_at) or v.last_checked_at <= ^checked_before),
        order_by: [asc: v.last_checked_at, asc: v.sandbox_id],
        limit: ^limit,
        select: {v, s.website_url}
    )
    |> Enum.map(fn {record, website_url} -> {to_domain(record), website_url} end)
  end

  @impl true
  def touch(sandbox_id, checked_at) do
    Repo.update_all(
      from(v in VerificationRecord, where: v.sandbox_id == ^sandbox_id),
      set: [last_checked_at: checked_at, updated_at: now()]
    )

    :ok
  end

  defp to_domain(%VerificationRecord{} = record) do
    %Verification{
      sandbox_id: record.sandbox_id,
      domain: record.domain,
      token: record.token,
      method: Verification.method_from_string(record.method),
      status: Verification.status_from_string(record.status),
      verified_at: record.verified_at,
      last_checked_at: record.last_checked_at,
      failure_count: record.failure_count,
      last_error: record.last_error,
      revoked_at: record.revoked_at
    }
  end

  defp new_token, do: 16 |> :crypto.strong_rand_bytes() |> Base.encode16(case: :lower)

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
