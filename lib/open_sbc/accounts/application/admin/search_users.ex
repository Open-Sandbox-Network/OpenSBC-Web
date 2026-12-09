defmodule OpenSbc.Accounts.Application.Admin.SearchUsers do
  @moduledoc false

  alias OpenSbc.Accounts.Application.Admin.AdminUserRepository
  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Site.Domain.Admin.Page

  @per_page 100
  @max_query 80

  @spec call(Viewer.t() | nil, term(), pos_integer()) ::
          {:ok,
           %{
             rows: [AdminUserRepository.list_row()],
             query: String.t(),
             page: pos_integer(),
             has_next: boolean()
           }}
          | {:error, :forbidden}
  def call(viewer, query, page) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      query = query |> Text.line() |> String.slice(0, @max_query)
      rows = AdminUserRepository.impl().search(query, Page.offset(page, @per_page), @per_page + 1)
      {rows, has_next} = Page.split(rows, @per_page)
      {:ok, %{rows: rows, query: query, page: page, has_next: has_next}}
    end
  end
end
