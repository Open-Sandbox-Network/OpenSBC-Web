defmodule OpenSbc.Community.Domain.UpdateComment do
  @moduledoc false

  alias OpenSbc.Community.Domain.TextInput

  @content_max 1000

  @spec content_max() :: pos_integer()
  def content_max, do: @content_max

  @spec validate(term()) ::
          {:ok, %{content: String.t()}} | {:error, {:invalid, [TextInput.field_error()]}}
  def validate(params) when is_map(params) do
    TextInput.gather(
      content: TextInput.required_text(params["content"], :content, "your comment", @content_max)
    )
  end

  def validate(_params), do: validate(%{})

  @spec deletable_by?(pos_integer(), pos_integer() | nil, boolean()) :: boolean()
  def deletable_by?(_author_id, _viewer_id, true), do: true

  def deletable_by?(author_id, viewer_id, false),
    do: is_integer(viewer_id) and author_id == viewer_id
end
