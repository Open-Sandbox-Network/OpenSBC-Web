defmodule OpenSbc.Directory.Application.Admin.DecideClaim do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.{AccountPolicy, ListingLimit}
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Admin.AdminClaimRepository
  alias OpenSbc.Directory.Domain.Admin.{ClaimDecision, EditHistory}
  alias OpenSbc.Records.Application.LogOwnershipChange
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term(), term()) ::
          {:ok, :approved | :rejected}
          | {:error, :forbidden | :not_found | {:invalid, [{atom(), String.t()}]}}
  def call(viewer, claim_id, decision) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, claim_id} <- Input.id(claim_id) do
      decide(AdminClaimRepository.impl(), claim_id, decision, viewer.id)
    end
  end

  defp decide(repository, claim_id, "approved", actor_id) do
    now = DateTime.utc_now(:second)

    repository.transaction(fn ->
      with {:ok, claim} <- repository.claim(claim_id),
           :ok <- approvable(repository, claim) do
        :ok = repository.grant_ownership(claim.sandbox_id, claim.user_id, actor_id, now)
        :ok = repository.mark(claim.id, "approved", actor_id, now)
        :ok = repository.reject_other_pending(claim.sandbox_id, claim.id, actor_id, now)
        :ok = repository.record_history(claim.sandbox_id, EditHistory.join(["owner"]), actor_id)

        :ok =
          LogOwnershipChange.call(
            claim.sandbox_id,
            {:claim_approved, claim.user_id},
            actor_id,
            now
          )

        {:ok, :approved}
      end
    end)
  end

  defp decide(repository, claim_id, "rejected", actor_id) do
    now = DateTime.utc_now(:second)

    repository.transaction(fn ->
      with {:ok, claim} <- repository.claim(claim_id),
           :ok <- ClaimDecision.rejectable(claim.status) do
        :ok = repository.mark(claim.id, "rejected", actor_id, now)
        {:ok, :rejected}
      end
    end)
  end

  defp decide(_repository, _claim_id, _decision, _actor_id) do
    {:error, {:invalid, [decision: "Choose to approve or reject the claim."]}}
  end

  defp approvable(repository, claim) do
    capacity = repository.capacity(claim.user_id)

    ClaimDecision.approvable(
      claim.status,
      repository.active_owner?(claim.sandbox_id),
      ListingLimit.remaining(capacity.listing_limit, capacity.owned)
    )
  end
end
