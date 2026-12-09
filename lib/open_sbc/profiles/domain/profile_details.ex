defmodule OpenSbc.Profiles.Domain.ProfileDetails do
  @moduledoc false

  alias OpenSbc.Profiles.Domain.FormText

  @display_name_max 64
  @bio_max 2000

  @type t :: %{display_name: String.t() | nil, bio: String.t() | nil}

  @spec display_name_max() :: pos_integer()
  def display_name_max, do: @display_name_max

  @spec bio_max() :: pos_integer()
  def bio_max, do: @bio_max

  @spec validate(map()) :: {:ok, t()} | {:error, {:invalid, [{atom(), String.t()}]}}
  def validate(attributes) do
    display_name =
      FormText.check(Map.get(attributes, :display_name), :line,
        max: @display_name_max,
        label: "the display name"
      )

    bio = FormText.check(Map.get(attributes, :bio), :text, max: @bio_max, label: "the bio")

    case {display_name, bio} do
      {{:ok, display_name}, {:ok, bio}} ->
        {:ok,
         %{display_name: FormText.blank_to_nil(display_name), bio: FormText.blank_to_nil(bio)}}

      _invalid ->
        {:error, {:invalid, errors(display_name: display_name, bio: bio)}}
    end
  end

  defp errors(results) do
    for {field, {:error, message}} <- results, do: {field, message}
  end
end
