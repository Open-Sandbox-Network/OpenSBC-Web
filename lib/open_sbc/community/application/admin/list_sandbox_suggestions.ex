defmodule OpenSbc.Community.Application.Admin.ListSandboxSuggestions do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.Admin.AdminSuggestionRepository
  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Site.Domain.Admin.{Input, Page}

  @per_page 20
  @statuses ["pending", "approved", "declined", "all"]
  @max_query 100

  @spec call(Viewer.t() | nil, map(), pos_integer()) ::
          {:ok,
           %{
             rows: [AdminSuggestionRepository.row()],
             status: String.t(),
             query: String.t(),
             page: pos_integer(),
             has_next: boolean()
           }}
          | {:error, :forbidden}
  def call(viewer, params, page) when is_map(params) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      status = Input.choice(Map.get(params, "status"), @statuses, "pending")
      query = params |> Map.get("q") |> Text.line() |> String.slice(0, @max_query)
      offset = Page.offset(page, @per_page)
      rows = AdminSuggestionRepository.impl().list(status, query, offset, @per_page + 1)
      {rows, has_next} = Page.split(rows, @per_page)
      {:ok, %{rows: rows, status: status, query: query, page: page, has_next: has_next}}
    end
  end
end
