defmodule OpenSbc.Community.Domain.Suggestion do
  @moduledoc false

  alias OpenSbc.Community.Domain.{TextInput, WebAddress}

  @title_max 120
  @details_max 3000
  @source_url_max 2048
  @decided_window_seconds 30 * 24 * 60 * 60

  @type fields :: %{title: String.t(), details: String.t(), source_url: String.t() | nil}

  @spec max_length(atom()) :: pos_integer()
  def max_length(:title), do: @title_max
  def max_length(:details), do: @details_max
  def max_length(:source_url), do: @source_url_max

  @spec validate(term()) :: {:ok, fields()} | {:error, {:invalid, [TextInput.field_error()]}}
  def validate(params) when is_map(params) do
    TextInput.gather(
      title: TextInput.required_line(params["title"], :title, "the title", @title_max),
      details: TextInput.required_text(params["details"], :details, "the details", @details_max),
      source_url: source_url(params["source_url"])
    )
  end

  def validate(_params), do: validate(%{})

  @spec open_for_votes?(map()) :: boolean()
  def open_for_votes?(%{status: status}), do: status == "pending"

  @spec decided_since(DateTime.t()) :: DateTime.t()
  def decided_since(%DateTime{} = now), do: DateTime.add(now, -@decided_window_seconds, :second)

  defp source_url(raw) do
    case TextInput.optional_line(raw, :source_url, "the source address", @source_url_max) do
      {:ok, nil} ->
        {:ok, nil}

      {:ok, value} ->
        case WebAddress.normalise(value, @source_url_max) do
          {:ok, url} -> {:ok, url}
          :error -> {:error, {:source_url, "Enter a full web address that starts with https://."}}
        end

      {:error, _too_long} = error ->
        error
    end
  end
end
