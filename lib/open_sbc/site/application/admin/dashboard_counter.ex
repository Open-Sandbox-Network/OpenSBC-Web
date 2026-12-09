defmodule OpenSbc.Site.Application.Admin.DashboardCounter do
  @moduledoc false

  @type counts :: %{
          pending_claims: non_neg_integer(),
          pending_suggestions: non_neg_integer(),
          pending_technology_suggestions: non_neg_integer(),
          lapsed_verifications: non_neg_integer(),
          users: non_neg_integer(),
          sandboxes: non_neg_integer(),
          written_reviews: non_neg_integer()
        }

  @callback counts() :: counts()

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
