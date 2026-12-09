defmodule OpenSbc.Directory.Application.Listings.ClaimRepository do
  @moduledoc false

  alias OpenSbc.Directory.Domain.Listings.{Claim, ClaimRules}

  @type facts :: %{
          has_active_owner: boolean(),
          pending: boolean(),
          owned_count: non_neg_integer()
        }

  @type new_claim :: %{
          sandbox_id: pos_integer(),
          user_id: pos_integer(),
          message: String.t()
        }

  @callback recent_for_user(user_id :: pos_integer(), limit :: pos_integer()) :: [Claim.t()]
  @callback facts(user_id :: pos_integer(), sandbox_id :: pos_integer()) :: facts()
  @callback create(new_claim(), decide :: (facts() -> ClaimRules.block() | nil)) ::
              {:ok, pos_integer()} | {:error, {:blocked, ClaimRules.block()}}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
