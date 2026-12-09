defmodule OpenSbc.Directory.Application.Listings.UpdateListing do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Application.Listings.{ListingRepository, StoreListingImages}
  alias OpenSbc.Directory.Domain.Listings.{ChangeCodes, ListingAccess, ListingFields}
  alias OpenSbc.Directory.Domain.SandboxSummary

  @name_taken "Another sandbox already uses this name."

  @spec call(Viewer.t() | nil, String.t(), map(), StoreListingImages.uploads()) ::
          {:ok, %{slug: String.t(), changed: boolean()}}
          | {:error, {:invalid, [{atom(), String.t()}]} | :locked | :not_found | :forbidden}
  def call(%Viewer{} = viewer, slug, params, uploads) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         :ok <- ListingAccess.authorize_edit(sandbox),
         {:ok, fields} <- ListingFields.parse(params),
         :ok <- check_name(sandbox, fields),
         {:ok, images} <- StoreListingImages.call(uploads) do
      save(viewer, sandbox, fields, images)
    end
  end

  def call(nil, _slug, _params, _uploads), do: {:error, :forbidden}

  defp check_name(%SandboxSummary{name: name}, %ListingFields{name: name}), do: :ok

  defp check_name(sandbox, fields) do
    if ListingRepository.impl().name_taken?(fields.name, sandbox.id),
      do: {:error, {:invalid, [name: @name_taken]}},
      else: :ok
  end

  defp save(viewer, sandbox, fields, images) do
    changes =
      sandbox
      |> ListingFields.from_summary()
      |> ChangeCodes.changes(fields)
      |> Map.merge(images)

    case ChangeCodes.codes(changes) do
      [] ->
        {:ok, %{slug: sandbox.slug, changed: false}}

      codes ->
        case ListingRepository.impl().update(sandbox.id, changes, codes, viewer.id) do
          :ok -> {:ok, %{slug: sandbox.slug, changed: true}}
          {:error, :name_taken} -> {:error, {:invalid, [name: @name_taken]}}
        end
    end
  end
end
