defmodule OpenSbc.Technologies.Infrastructure.EctoTechnologyCatalogue do
  @moduledoc false

  @behaviour OpenSbc.Technologies.Application.TechnologyCatalogue

  import Ecto.Query

  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo
  alias OpenSbc.Technologies.Domain.{Category, Technology}
  alias OpenSbc.Technologies.Infrastructure.{CategoryRecord, TechnologyRecord}

  @impl true
  def list_categories do
    CategoryRecord
    |> Repo.all()
    |> Enum.map(&to_category/1)
    |> Category.sort()
  end

  @impl true
  def fetch_category(id) do
    case Repo.get(CategoryRecord, id) do
      nil -> {:error, :not_found}
      record -> {:ok, to_category(record)}
    end
  end

  @impl true
  def fetch_category_by_slug(slug) do
    case Repo.get_by(CategoryRecord, slug: slug) do
      nil -> {:error, :not_found}
      record -> {:ok, to_category(record)}
    end
  end

  @impl true
  def list_technologies do
    technology_query()
    |> order_by([technology], asc: fragment("lower(?)", technology.name), asc: technology.id)
    |> Repo.all()
    |> Enum.map(&to_technology/1)
  end

  @impl true
  def fetch_technology(id) do
    technology_query()
    |> where([technology], technology.id == ^id)
    |> fetch_one()
  end

  @impl true
  def fetch_technology_by_slug(slug) do
    technology_query()
    |> where([technology], technology.slug == ^slug)
    |> fetch_one()
  end

  @impl true
  def default_category_names(technology_id) do
    Repo.all(
      from category in CategoryRecord,
        join: link in "technology_category_links",
        on: link.category_id == category.id,
        where: link.technology_id == ^technology_id,
        select: category
    )
    |> Enum.map(&to_category/1)
    |> Category.sort()
    |> Enum.map(& &1.name)
  end

  @spec to_category(%CategoryRecord{}) :: Category.t()
  def to_category(%CategoryRecord{} = record) do
    %Category{
      id: record.id,
      name: record.name,
      slug: record.slug,
      group_name: record.group_name,
      position: record.position
    }
  end

  @spec to_technology({%TechnologyRecord{}, String.t() | nil}) :: Technology.t()
  def to_technology({%TechnologyRecord{} = record, icon_file}) do
    %Technology{id: record.id, name: record.name, slug: record.slug, icon_file: icon_file}
  end

  defp technology_query do
    from technology in TechnologyRecord,
      left_join: icon in MediaRecord,
      on: icon.id == technology.icon_media_id,
      select: {technology, coalesce(icon.display_file, icon.original_file)}
  end

  defp fetch_one(query) do
    case Repo.one(query) do
      nil -> {:error, :not_found}
      row -> {:ok, to_technology(row)}
    end
  end
end
