defmodule OpenSbc.Profiles.Application.UpdateProfile do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Media.Application.StoreImage
  alias OpenSbc.Media.Domain.Image
  alias OpenSbc.Profiles.Application.ProfileRepository
  alias OpenSbc.Profiles.Domain.ProfileDetails
  alias OpenSbc.Protection.Application.CheckRate

  @saves_per_window 20
  @window_seconds 600

  @type attributes :: %{
          display_name: term(),
          bio: term(),
          avatar_upload: Path.t() | nil,
          banner_upload: Path.t() | nil,
          avatar_from_sandbox: pos_integer() | nil,
          clear_avatar: boolean(),
          clear_banner: boolean()
        }

  @spec call(Viewer.t(), attributes()) ::
          {:ok, String.t()}
          | {:error, :rate_limited | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, attributes) do
    with :ok <- CheckRate.call("profile-update", viewer.id, @saves_per_window, @window_seconds),
         {:ok, details} <- ProfileDetails.validate(attributes),
         {:ok, avatar} <- avatar_change(viewer, attributes),
         {:ok, banner} <- banner_change(attributes) do
      :ok =
        ProfileRepository.impl().update_profile(
          viewer.id,
          details |> Map.merge(avatar) |> Map.merge(banner)
        )

      {:ok, viewer.username}
    end
  end

  defp avatar_change(viewer, attributes) do
    with {:ok, change} <- avatar_choice(viewer, attributes) do
      case Map.get(attributes, :avatar_upload) do
        path when is_binary(path) -> store(path, :avatar, :avatar_media_id, :avatar)
        _none -> {:ok, change}
      end
    end
  end

  defp avatar_choice(viewer, attributes) do
    case Map.get(attributes, :avatar_from_sandbox) do
      sandbox_id when is_integer(sandbox_id) ->
        case ProfileRepository.impl().owned_sandbox_icon(viewer.id, sandbox_id) do
          {:ok, media_id} ->
            {:ok, %{avatar_media_id: media_id}}

          {:error, :not_found} ->
            {:error,
             {:invalid, [avatar_from_sandbox: "Choose a sandbox you own that has an icon."]}}
        end

      _none ->
        if Map.get(attributes, :clear_avatar) == true,
          do: {:ok, %{avatar_media_id: nil}},
          else: {:ok, %{}}
    end
  end

  defp banner_change(attributes) do
    case Map.get(attributes, :banner_upload) do
      path when is_binary(path) ->
        store(path, :profile_banner, :banner_media_id, :banner)

      _none ->
        if Map.get(attributes, :clear_banner) == true,
          do: {:ok, %{banner_media_id: nil}},
          else: {:ok, %{}}
    end
  end

  defp store(path, slot, column, field) do
    case StoreImage.call(path, slot) do
      {:ok, %Image{id: id}} -> {:ok, %{column => id}}
      {:error, reason} -> {:error, {:invalid, [{field, image_message(reason, slot)}]}}
    end
  end

  defp image_message(:too_large, slot),
    do: "Choose an image under #{div(Image.slot_limits(slot).max_bytes, 1024 * 1024)} MB."

  defp image_message(:unsupported_image, _slot), do: "Choose a PNG, JPEG, WebP or GIF image."

  defp image_message(:too_many_pixels, slot),
    do: "Choose an image no wider or taller than #{Image.slot_limits(slot).max_side} pixels."

  defp image_message(:storage_failed, _slot),
    do: "We could not save that image. Try again in a moment."

  defp image_message(_unreadable, _slot), do: "We could not read that image. Choose another file."
end
