defmodule OpenSbc.Directory.Application.Listings.SubmitClaim do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Application.Listings.ClaimRepository
  alias OpenSbc.Directory.Domain.Listings.ClaimRules
  alias OpenSbc.Protection.Application.CheckRate

  @attempts_per_hour 5

  @spec call(Viewer.t() | nil, String.t(), map()) ::
          {:ok, %{slug: String.t()}}
          | {:error,
             {:invalid, [{:message, String.t()}]}
             | {:blocked, ClaimRules.block()}
             | :rate_limited
             | :not_found
             | :forbidden}
  def call(%Viewer{} = viewer, slug, params) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         {:ok, message} <- ClaimRules.parse_message(params),
         decide = fn facts -> claim_block(facts, sandbox, viewer) end,
         :ok <- precheck(viewer, sandbox, decide),
         :ok <- CheckRate.call("listing-claim", viewer.id, @attempts_per_hour, 3_600),
         {:ok, _claim_id} <-
           ClaimRepository.impl().create(
             %{sandbox_id: sandbox.id, user_id: viewer.id, message: message},
             decide
           ) do
      {:ok, %{slug: sandbox.slug}}
    end
  end

  def call(nil, _slug, _params), do: {:error, :forbidden}

  defp precheck(viewer, sandbox, decide) do
    case decide.(ClaimRepository.impl().facts(viewer.id, sandbox.id)) do
      nil -> :ok
      block -> {:error, {:blocked, block}}
    end
  end

  defp claim_block(facts, sandbox, viewer) do
    facts
    |> Map.put(:published, sandbox.published)
    |> ClaimRules.submit_block(viewer.listing_limit)
  end
end
