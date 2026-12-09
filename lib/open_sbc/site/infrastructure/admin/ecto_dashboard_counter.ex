defmodule OpenSbc.Site.Infrastructure.Admin.EctoDashboardCounter do
  @moduledoc false

  @behaviour OpenSbc.Site.Application.Admin.DashboardCounter

  import Ecto.Query

  alias OpenSbc.Repo

  @impl true
  def counts do
    %{
      pending_claims: tally(from c in "sandbox_claims", where: c.status == "pending"),
      pending_suggestions: tally(from s in "sandbox_suggestions", where: s.status == "pending"),
      pending_technology_suggestions:
        tally(from s in "technology_suggestions", where: s.status == "pending"),
      lapsed_verifications: tally(from v in "sandbox_verifications", where: v.status == "lapsed"),
      users: tally("users"),
      sandboxes: tally("sandboxes"),
      written_reviews: tally(from r in "reviews", where: not is_nil(r.body))
    }
  end

  defp tally(query), do: Repo.aggregate(query, :count)
end
