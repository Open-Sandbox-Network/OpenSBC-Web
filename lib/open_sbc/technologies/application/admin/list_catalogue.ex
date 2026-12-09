defmodule OpenSbc.Technologies.Application.Admin.ListCatalogue do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Technologies.Application.Admin.AdminTechnologyRepository
  alias OpenSbc.Technologies.Domain.Admin.CategoryGroup

  @max_query 80

  @spec call(Viewer.t() | nil, term()) ::
          {:ok,
           %{
             technologies: [AdminTechnologyRepository.list_row()],
             groups: [{String.t(), [CategoryGroup.category()]}],
             query: String.t()
           }}
          | {:error, :forbidden}
  def call(viewer, query) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      repository = AdminTechnologyRepository.impl()
      query = query |> Text.line() |> String.slice(0, @max_query)

      {:ok,
       %{
         technologies: repository.list(query),
         groups: CategoryGroup.grouped(repository.categories()),
         query: query
       }}
    end
  end
end
