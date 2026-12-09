defmodule OpenSbc.Technologies.Application.Admin.CreateTechnology do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Technologies.Application.Admin.{AdminTechnologyRepository, StoreTechnologyIcon}
  alias OpenSbc.Technologies.Domain.Admin.TechnologyInput

  @spec call(Viewer.t() | nil, map(), Path.t() | nil) ::
          {:ok, String.t()} | {:error, :forbidden | {:invalid, [{atom(), String.t()}]}}
  def call(viewer, params, icon_path) when is_map(params) do
    repository = AdminTechnologyRepository.impl()

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, attrs} <- TechnologyInput.parse(params, category_ids(repository)),
         :ok <- free_slug(repository, attrs.slug),
         {:ok, icon} <- StoreTechnologyIcon.call(icon_path),
         {:ok, _id} <- repository.create(Map.merge(attrs, icon), viewer.id) do
      {:ok, attrs.name}
    end
  end

  defp category_ids(repository), do: Enum.map(repository.categories(), & &1.id)

  defp free_slug(repository, slug) do
    case repository.slug_owner(slug) do
      nil -> :ok
      _other -> TechnologyInput.slug_taken_error()
    end
  end
end
