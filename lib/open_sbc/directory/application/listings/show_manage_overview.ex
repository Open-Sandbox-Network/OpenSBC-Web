defmodule OpenSbc.Directory.Application.Listings.ShowManageOverview do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Application.Listings.{ClaimRepository, ListingRepository}
  alias OpenSbc.Directory.Domain.Listings.{Claim, ClaimRules, ListingLimit, OwnedListing}
  alias OpenSbc.Directory.Domain.SandboxSummary

  @recent_claims 10

  @type claim_target ::
          nil | :not_found | %{sandbox: SandboxSummary.t(), block: ClaimRules.block() | nil}

  @type overview :: %{
          owned: [OwnedListing.t()],
          quota: ListingLimit.quota(),
          claims: [Claim.t()],
          claim_target: claim_target()
        }

  @spec call(Viewer.t(), String.t() | nil) :: {:ok, overview()}
  def call(%Viewer{} = viewer, claim_slug) do
    owned = ListingRepository.impl().owned_listings(viewer.id)

    {:ok,
     %{
       owned: owned,
       quota: ListingLimit.quota(viewer.listing_limit, length(owned)),
       claims: ClaimRepository.impl().recent_for_user(viewer.id, @recent_claims),
       claim_target: claim_target(viewer, claim_slug)
     }}
  end

  defp claim_target(_viewer, nil), do: nil

  defp claim_target(viewer, slug) do
    case FetchSandboxSummary.call(slug, viewer) do
      {:ok, sandbox} ->
        facts =
          Map.put(
            ClaimRepository.impl().facts(viewer.id, sandbox.id),
            :published,
            sandbox.published
          )

        %{sandbox: sandbox, block: ClaimRules.submit_block(facts, viewer.listing_limit)}

      {:error, :not_found} ->
        :not_found
    end
  end
end
