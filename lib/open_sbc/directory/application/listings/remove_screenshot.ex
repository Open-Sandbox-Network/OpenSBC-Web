defmodule OpenSbc.Directory.Application.Listings.RemoveScreenshot do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Application.Listings.ListingRepository
  alias OpenSbc.Directory.Domain.Listings.ListingAccess

  @spec call(Viewer.t() | nil, String.t(), pos_integer()) ::
          {:ok, %{slug: String.t()}} | {:error, :locked | :not_found | :forbidden}
  def call(%Viewer{} = viewer, slug, screenshot_id) when is_integer(screenshot_id) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         :ok <- ListingAccess.authorize_edit(sandbox),
         :ok <- ListingRepository.impl().remove_screenshot(sandbox.id, screenshot_id, viewer.id) do
      {:ok, %{slug: sandbox.slug}}
    end
  end

  def call(nil, _slug, _screenshot_id), do: {:error, :forbidden}
end
