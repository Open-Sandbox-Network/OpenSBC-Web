defmodule OpenSbc.Technologies.Application.Admin.UpdateTechnology do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.Input
  alias OpenSbc.Technologies.Application.Admin.{AdminTechnologyRepository, StoreTechnologyIcon}
  alias OpenSbc.Technologies.Domain.Admin.TechnologyInput

  @spec call(Viewer.t() | nil, term(), map(), Path.t() | nil) ::
          {:ok, String.t()}
          | {:error, :forbidden | :not_found | {:invalid, [{atom(), String.t()}]}}
  def call(viewer, id, params, icon_path) when is_map(params) do
    repository = AdminTechnologyRepository.impl()

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, _technology} <- repository.fetch(id),
         {:ok, attrs} <- TechnologyInput.parse(params, category_ids(repository)),
         :ok <- free_slug(repository, attrs.slug, id),
         {:ok, icon} <- StoreTechnologyIcon.call(icon_path),
         :ok <- repository.update(id, Map.merge(attrs, icon)) do
      {:ok, attrs.name}
    end
  end

  defp category_ids(repository), do: Enum.map(repository.categories(), & &1.id)

  defp free_slug(repository, slug, id) do
    case repository.slug_owner(slug) do
      nil -> :ok
      ^id -> :ok
      _other -> TechnologyInput.slug_taken_error()
    end
  end
end
