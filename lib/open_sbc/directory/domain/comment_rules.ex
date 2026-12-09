defmodule OpenSbc.Directory.Domain.CommentRules do
  @moduledoc false

  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Input.Domain.Text

  @max_length 1000
  @max_bytes 16_000

  @spec max_length() :: pos_integer()
  def max_length, do: @max_length

  @spec clean_body(term()) :: {:ok, String.t()} | {:error, {:invalid, [{:body, String.t()}]}}
  def clean_body(raw) when is_binary(raw) and byte_size(raw) > @max_bytes, do: too_long()

  def clean_body(raw) do
    body = Text.text(raw)

    cond do
      body == "" -> {:error, {:invalid, [body: "Enter a comment."]}}
      Text.too_long?(body, @max_length) -> too_long()
      true -> {:ok, body}
    end
  end

  @spec can_remove?(SandboxSummary.t(), pos_integer() | nil, pos_integer()) :: boolean()
  def can_remove?(%SandboxSummary{viewer_is_staff: true}, _viewer_id, _author_id), do: true
  def can_remove?(%SandboxSummary{viewer_owns: true}, _viewer_id, _author_id), do: true

  def can_remove?(%SandboxSummary{}, viewer_id, author_id) when is_integer(viewer_id),
    do: viewer_id == author_id

  def can_remove?(%SandboxSummary{}, _viewer_id, _author_id), do: false

  defp too_long,
    do: {:error, {:invalid, [body: "Use #{@max_length} characters or fewer for your comment."]}}
end
