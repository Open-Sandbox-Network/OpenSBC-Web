defmodule OpenSbc.Verification.Application.Admin.AdminVerificationRepository do
  @moduledoc false

  @type row :: %{
          sandbox_id: pos_integer(),
          sandbox_name: String.t(),
          sandbox_slug: String.t(),
          website_url: String.t() | nil,
          domain: String.t(),
          status: String.t(),
          method: String.t() | nil,
          verified_at: DateTime.t() | nil,
          last_checked_at: DateTime.t() | nil,
          failure_count: non_neg_integer(),
          last_error: String.t() | nil,
          revoked_by: String.t() | nil,
          revoked_at: DateTime.t() | nil
        }

  @callback list() :: [row()]
  @callback revoke(sandbox_id :: pos_integer(), actor_id :: pos_integer(), now :: DateTime.t()) ::
              {:ok, String.t()} | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
