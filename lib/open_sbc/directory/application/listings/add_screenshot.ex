defmodule OpenSbc.Directory.Application.Listings.AddScreenshot do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Application.Listings.ListingRepository
  alias OpenSbc.Directory.Domain.Listings.{ListingAccess, Screenshot, UploadMessages}
  alias OpenSbc.Media.Application.StoreImage

  @spec call(Viewer.t() | nil, String.t(), Path.t() | nil, map()) ::
          {:ok, %{slug: String.t()}}
          | {:error, {:invalid, [{atom(), String.t()}]} | :locked | :not_found | :forbidden}
  def call(%Viewer{} = viewer, slug, upload_path, params) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         :ok <- ListingAccess.authorize_edit(sandbox),
         :ok <- check_room(sandbox.id),
         {:ok, caption} <- Screenshot.parse_caption(params),
         {:ok, image} <- store(upload_path),
         :ok <- add(sandbox.id, image.id, caption, viewer.id) do
      {:ok, %{slug: sandbox.slug}}
    end
  end

  def call(nil, _slug, _upload_path, _params), do: {:error, :forbidden}

  defp check_room(sandbox_id) do
    if ListingRepository.impl().screenshot_count(sandbox_id) < Screenshot.max_per_listing(),
      do: :ok,
      else: limit_reached()
  end

  defp store(nil), do: invalid_file(UploadMessages.missing_screenshot())

  defp store(path) do
    case StoreImage.call(path, :screenshot) do
      {:ok, image} -> {:ok, image}
      {:error, :empty} -> invalid_file(UploadMessages.missing_screenshot())
      {:error, reason} -> invalid_file(UploadMessages.message(:screenshot, reason))
    end
  end

  defp add(sandbox_id, media_id, caption, actor_id) do
    case ListingRepository.impl().add_screenshot(
           sandbox_id,
           media_id,
           caption,
           actor_id,
           Screenshot.max_per_listing()
         ) do
      :ok -> :ok
      {:error, :too_many} -> limit_reached()
    end
  end

  defp limit_reached, do: invalid_file(Screenshot.limit_reached_message())

  defp invalid_file(message), do: {:error, {:invalid, [file: message]}}
end
