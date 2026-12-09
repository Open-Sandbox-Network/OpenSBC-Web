defmodule OpenSbc.Technologies.Application.Admin.ListTechnologySuggestions do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.{Input, Page}

  alias OpenSbc.Technologies.Application.Admin.{
    AdminTechnologyRepository,
    AdminTechnologySuggestionRepository
  }

  alias OpenSbc.Technologies.Domain.Admin.CategoryGroup

  @per_page 20
  @statuses ["pending", "approved", "declined", "all"]

  @spec call(Viewer.t() | nil, term(), pos_integer()) ::
          {:ok,
           %{
             rows: [AdminTechnologySuggestionRepository.row()],
             category_options: [{String.t(), [{String.t(), pos_integer()}]}],
             status: String.t(),
             page: pos_integer(),
             has_next: boolean()
           }}
          | {:error, :forbidden}
  def call(viewer, status, page) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      status = Input.choice(status, @statuses, "pending")
      offset = Page.offset(page, @per_page)
      rows = AdminTechnologySuggestionRepository.impl().list(status, offset, @per_page + 1)
      {rows, has_next} = Page.split(rows, @per_page)

      {:ok,
       %{
         rows: rows,
         category_options:
           CategoryGroup.select_options(AdminTechnologyRepository.impl().categories()),
         status: status,
         page: page,
         has_next: has_next
       }}
    end
  end
end
