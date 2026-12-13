defmodule OpenSbc.Media.Domain.Image do
  @moduledoc false

  @enforce_keys [:id, :original_file]
  defstruct [:id, :original_file, :original_type, :original_size, :display_file, :width, :height]

  @type t :: %__MODULE__{
          id: String.t() | nil,
          original_file: String.t(),
          original_type: String.t() | nil,
          original_size: non_neg_integer() | nil,
          display_file: String.t() | nil,
          width: pos_integer() | nil,
          height: pos_integer() | nil
        }

  @slots %{
    avatar: %{max_bytes: 2 * 1024 * 1024, max_side: 4096},
    profile_banner: %{max_bytes: 4 * 1024 * 1024, max_side: 8192},
    sandbox_icon: %{max_bytes: 2 * 1024 * 1024, max_side: 4096},
    sandbox_banner: %{max_bytes: 4 * 1024 * 1024, max_side: 8192},
    screenshot: %{max_bytes: 4 * 1024 * 1024, max_side: 8192},
    update_cover: %{max_bytes: 2 * 1024 * 1024, max_side: 8192},
    technology_icon: %{max_bytes: 64 * 1024, max_side: 64}
  }

  @largest_side @slots |> Map.values() |> Enum.map(& &1.max_side) |> Enum.max()

  @type slot ::
          :avatar
          | :profile_banner
          | :sandbox_icon
          | :sandbox_banner
          | :screenshot
          | :update_cover
          | :technology_icon

  @spec slot_limits(slot()) :: %{max_bytes: pos_integer(), max_side: pos_integer()}
  def slot_limits(slot), do: Map.fetch!(@slots, slot)

  @spec largest_pixel_count() :: pos_integer()
  def largest_pixel_count, do: @largest_side * @largest_side

  @spec best_file(t()) :: String.t()
  def best_file(%__MODULE__{display_file: display}) when is_binary(display), do: display
  def best_file(%__MODULE__{original_file: original}), do: original
end
