defmodule OpenSbc.Media.Infrastructure.EctoImageRepository do
  @moduledoc false

  @behaviour OpenSbc.Media.Application.ImageRepository

  alias OpenSbc.Media.Domain.Image
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo

  @impl true
  def insert(%Image{} = image) do
    %MediaRecord{
      id: image.id || Ecto.UUID.generate(),
      original_file: image.original_file,
      original_type: image.original_type,
      original_size: image.original_size || 0,
      display_file: image.display_file,
      width: image.width,
      height: image.height
    }
    |> Repo.insert()
    |> case do
      {:ok, record} -> {:ok, to_domain(record)}
      {:error, changeset} -> {:error, changeset}
    end
  end

  @impl true
  def fetch(id) do
    case Repo.get(MediaRecord, id) do
      nil -> {:error, :not_found}
      record -> {:ok, to_domain(record)}
    end
  end

  def to_domain(%MediaRecord{} = record) do
    %Image{
      id: record.id,
      original_file: record.original_file,
      original_type: record.original_type,
      original_size: record.original_size,
      display_file: record.display_file,
      width: record.width,
      height: record.height
    }
  end
end
