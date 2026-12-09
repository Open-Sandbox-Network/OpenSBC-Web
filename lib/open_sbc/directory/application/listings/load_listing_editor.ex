defmodule OpenSbc.Directory.Application.Listings.LoadListingEditor do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Application.Listings.ListingRepository
  alias OpenSbc.Directory.Domain.Listings.{ListingAccess, Screenshot}
  alias OpenSbc.Directory.Domain.SandboxSummary

  @type editor :: %{
          sandbox: SandboxSummary.t(),
          screenshots: [Screenshot.t()],
          locked_for_owner: boolean(),
          screenshot_limit: pos_integer()
        }

  @spec call(Viewer.t() | nil, String.t()) :: {:ok, editor()} | {:error, :not_found | :forbidden}
  def call(%Viewer{} = viewer, slug) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         :ok <- ListingAccess.authorize_manage(sandbox) do
      {:ok,
       %{
         sandbox: sandbox,
         screenshots: ListingRepository.impl().screenshots(sandbox.id),
         locked_for_owner: ListingAccess.locked_for_owner?(sandbox),
         screenshot_limit: Screenshot.max_per_listing()
       }}
    end
  end

  def call(nil, _slug), do: {:error, :forbidden}
end
