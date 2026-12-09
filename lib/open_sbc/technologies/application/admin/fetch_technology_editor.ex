defmodule OpenSbc.Technologies.Application.Admin.FetchTechnologyEditor do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.Input
  alias OpenSbc.Technologies.Application.Admin.AdminTechnologyRepository
  alias OpenSbc.Technologies.Domain.Admin.CategoryGroup

  @spec call(Viewer.t() | nil, term()) ::
          {:ok,
           %{
             technology: AdminTechnologyRepository.editor(),
             groups: [{String.t(), [CategoryGroup.category()]}]
           }}
          | {:error, :forbidden | :not_found}
  def call(viewer, id) do
    repository = AdminTechnologyRepository.impl()

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, technology} <- repository.fetch(id) do
      {:ok, %{technology: technology, groups: CategoryGroup.grouped(repository.categories())}}
    end
  end
end
