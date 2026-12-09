defmodule OpenSbc.Reviews.Application.Admin.ListWrittenReviews do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Reviews.Application.Admin.AdminReviewRepository
  alias OpenSbc.Site.Domain.Admin.Page

  @per_page 20

  @spec call(Viewer.t() | nil, pos_integer()) ::
          {:ok,
           %{
             view: String.t(),
             rows: [AdminReviewRepository.row()],
             page: pos_integer(),
             has_next: boolean()
           }}
          | {:error, :forbidden}
  def call(viewer, page) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      rows = AdminReviewRepository.impl().written(Page.offset(page, @per_page), @per_page + 1)
      {rows, has_next} = Page.split(rows, @per_page)
      {:ok, %{view: "reviews", rows: rows, page: page, has_next: has_next}}
    end
  end
end
