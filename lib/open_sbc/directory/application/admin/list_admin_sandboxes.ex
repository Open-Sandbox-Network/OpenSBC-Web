defmodule OpenSbc.Directory.Application.Admin.ListAdminSandboxes do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Admin.AdminSandboxRepository
  alias OpenSbc.Directory.Domain.Admin.SandboxFilters
  alias OpenSbc.Site.Domain.Admin.Page

  @per_page 18

  @spec call(Viewer.t() | nil, map(), pos_integer()) ::
          {:ok,
           %{
             rows: [AdminSandboxRepository.list_row()],
             filters: SandboxFilters.t(),
             page: pos_integer(),
             has_next: boolean()
           }}
          | {:error, :forbidden}
  def call(viewer, params, page) when is_map(params) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      filters = SandboxFilters.from_params(params)

      rows =
        AdminSandboxRepository.impl().list(filters, Page.offset(page, @per_page), @per_page + 1)

      {rows, has_next} = Page.split(rows, @per_page)

      {:ok, %{rows: rows, filters: filters, page: page, has_next: has_next}}
    end
  end
end
