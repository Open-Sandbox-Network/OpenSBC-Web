defmodule OpenSbc.Directory.Application.Admin.AdminClaimRepository do
  @moduledoc false

  @type row :: %{
          id: pos_integer(),
          message: String.t(),
          status: String.t(),
          inserted_at: DateTime.t(),
          reviewed_at: DateTime.t() | nil,
          reviewer: String.t() | nil,
          sandbox: %{id: pos_integer(), slug: String.t(), name: String.t(), published: boolean()},
          user: %{id: pos_integer(), username: String.t(), display_name: String.t() | nil},
          listing_limit: integer() | nil,
          owned: non_neg_integer(),
          has_owner: boolean()
        }

  @type claim :: %{
          id: pos_integer(),
          sandbox_id: pos_integer(),
          user_id: pos_integer(),
          status: String.t()
        }

  @callback list(status :: String.t(), offset :: non_neg_integer(), limit :: pos_integer()) ::
              [row()]
  @callback transaction((-> {:ok, term()} | {:error, term()})) :: {:ok, term()} | {:error, term()}
  @callback claim(id :: pos_integer()) :: {:ok, claim()} | {:error, :not_found}
  @callback active_owner?(sandbox_id :: pos_integer()) :: boolean()
  @callback capacity(user_id :: pos_integer()) :: %{
              listing_limit: integer() | nil,
              owned: non_neg_integer()
            }
  @callback grant_ownership(
              sandbox_id :: pos_integer(),
              user_id :: pos_integer(),
              actor_id :: pos_integer(),
              now :: DateTime.t()
            ) :: :ok
  @callback mark(
              claim_id :: pos_integer(),
              status :: String.t(),
              actor_id :: pos_integer(),
              now :: DateTime.t()
            ) :: :ok
  @callback reject_other_pending(
              sandbox_id :: pos_integer(),
              except_claim_id :: pos_integer(),
              actor_id :: pos_integer(),
              now :: DateTime.t()
            ) :: :ok
  @callback record_history(
              sandbox_id :: pos_integer(),
              fields :: String.t(),
              actor_id :: pos_integer()
            ) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
