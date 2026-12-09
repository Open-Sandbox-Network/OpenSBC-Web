defmodule OpenSbc.Directory.Domain.Listings.Screenshot do
  @moduledoc false

  alias OpenSbc.Input.Domain.Text

  @max_per_listing 12
  @caption_max 160

  @enforce_keys [:id, :file]
  defstruct [:id, :file, :caption, position: 0]

  @type t :: %__MODULE__{
          id: pos_integer(),
          file: String.t(),
          caption: String.t() | nil,
          position: non_neg_integer()
        }

  @spec max_per_listing() :: pos_integer()
  def max_per_listing, do: @max_per_listing

  @spec caption_max() :: pos_integer()
  def caption_max, do: @caption_max

  @spec parse_caption(map()) ::
          {:ok, String.t() | nil} | {:error, {:invalid, [{:caption, String.t()}]}}
  def parse_caption(params) when is_map(params) do
    case Text.fetch(params, "caption") do
      {:ok, raw} -> check_caption(Text.line(raw))
      :error -> {:error, {:invalid, [caption: "Enter text for the caption."]}}
    end
  end

  @spec limit_reached_message() :: String.t()
  def limit_reached_message, do: "A sandbox can have at most #{@max_per_listing} screenshots."

  defp check_caption(""), do: {:ok, nil}

  defp check_caption(caption) do
    if Text.too_long?(caption, @caption_max),
      do:
        {:error,
         {:invalid, [caption: "Use #{@caption_max} characters or fewer for the caption."]}},
      else: {:ok, caption}
  end
end
