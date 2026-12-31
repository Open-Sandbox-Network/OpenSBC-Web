defmodule OpenSbc.Accounts.Application.Admin.SearchUsers do
  @moduledoc false

  alias OpenSbc.Accounts.Application.Admin.AdminUserRepository
  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Admin.UserFilters
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.Page

  @per_page 100

  @spec call(Viewer.t() | nil, map(), pos_integer()) ::
          {:ok,
           %{
             rows: [AdminUserRepository.list_row()],
             filters: UserFilters.t(),
             page: pos_integer(),
             has_next: boolean()
           }}
          | {:error, :forbidden}
  def call(viewer, params, page) when is_map(params) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      filters = UserFilters.from_params(params)

      rows =
        AdminUserRepository.impl().search(filters, Page.offset(page, @per_page), @per_page + 1)

      {rows, has_next} = Page.split(rows, @per_page)
      {:ok, %{rows: rows, filters: filters, page: page, has_next: has_next}}
    end
  end
end
