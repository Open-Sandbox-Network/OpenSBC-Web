defmodule OpenSbc.Directory.Application.Admin.CreateSandbox do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Admin.AdminSandboxRepository
  alias OpenSbc.Directory.Domain.Admin.ListingFields
  alias OpenSbc.Directory.Domain.Naming

  @spec call(Viewer.t() | nil, map()) ::
          {:ok, pos_integer()} | {:error, :forbidden | {:invalid, ListingFields.errors()}}
  def call(viewer, params) when is_map(params) do
    repository = AdminSandboxRepository.impl()

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, attrs} <- ListingFields.parse(params),
         :ok <- free_name(repository, attrs.name) do
      slug = Naming.unique_slug(attrs.name, &repository.slug_taken?/1)
      repository.create(Map.put(attrs, :slug, slug), viewer.id)
    end
  end

  defp free_name(repository, name) do
    if repository.name_taken?(name, nil),
      do: {:error, {:invalid, [name: "Another sandbox already uses this name."]}},
      else: :ok
  end
end
