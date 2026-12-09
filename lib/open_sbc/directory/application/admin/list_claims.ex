defmodule OpenSbc.Directory.Application.Admin.ListClaims do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.{AccountPolicy, ListingLimit}
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Admin.AdminClaimRepository
  alias OpenSbc.Directory.Domain.Admin.ClaimDecision
  alias OpenSbc.Site.Domain.Admin.{Input, Page}

  @per_page 20

  @spec call(Viewer.t() | nil, term(), pos_integer()) ::
          {:ok,
           %{
             rows: [map()],
             status: String.t(),
             page: pos_integer(),
             has_next: boolean()
           }}
          | {:error, :forbidden}
  def call(viewer, status, page) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      status = Input.choice(status, ClaimDecision.statuses(), "pending")
      rows = AdminClaimRepository.impl().list(status, Page.offset(page, @per_page), @per_page + 1)
      {rows, has_next} = Page.split(rows, @per_page)

      {:ok,
       %{
         rows: Enum.map(rows, &with_capacity/1),
         status: status,
         page: page,
         has_next: has_next
       }}
    end
  end

  defp with_capacity(row) do
    Map.merge(row, %{
      limit: ListingLimit.effective(row.listing_limit),
      remaining: ListingLimit.remaining(row.listing_limit, row.owned)
    })
  end
end
