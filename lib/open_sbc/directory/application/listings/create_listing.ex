defmodule OpenSbc.Directory.Application.Listings.CreateListing do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Listings.{ListingRepository, StoreListingImages}
  alias OpenSbc.Directory.Domain.Listings.{ListingFields, ListingLimit}
  alias OpenSbc.Protection.Application.CheckRate

  @attempts_per_hour 5
  @name_taken "A sandbox with this name is already listed. Open its page and claim it instead."

  @spec call(Viewer.t() | nil, map(), StoreListingImages.uploads()) ::
          {:ok, %{id: pos_integer(), slug: String.t()}}
          | {:error,
             {:invalid, [{atom(), String.t()}]} | :rate_limited | :limit_reached | :forbidden}
  def call(%Viewer{} = viewer, params, uploads) do
    with {:ok, fields} <- ListingFields.parse(params),
         :ok <- CheckRate.call("listing-create", viewer.id, @attempts_per_hour, 3_600),
         :ok <- precheck(viewer, fields),
         {:ok, images} <- StoreListingImages.call(uploads) do
      attributes = fields |> ListingFields.to_attributes() |> Map.merge(images)

      case ListingRepository.impl().create(attributes, viewer.id, &block(&1, viewer)) do
        {:ok, created} -> {:ok, created}
        {:error, reason} -> refusal(reason)
      end
    end
  end

  def call(nil, _params, _uploads), do: {:error, :forbidden}

  defp precheck(viewer, fields) do
    facts = ListingRepository.impl().create_facts(viewer.id, fields.name)

    case block(facts, viewer) do
      nil -> :ok
      reason -> refusal(reason)
    end
  end

  defp block(%{owned_count: owned, name_taken: name_taken}, viewer) do
    cond do
      not ListingLimit.capacity?(viewer.listing_limit, owned) -> :limit_reached
      name_taken -> :name_taken
      true -> nil
    end
  end

  defp refusal(:name_taken), do: {:error, {:invalid, [name: @name_taken]}}
  defp refusal(:limit_reached), do: {:error, :limit_reached}
end
