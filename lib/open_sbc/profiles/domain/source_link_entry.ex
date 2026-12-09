defmodule OpenSbc.Profiles.Domain.SourceLinkEntry do
  @moduledoc false

  alias OpenSbc.Profiles.Domain.{FormText, SourceLink}

  @limit 10
  @label_max 60

  @type t :: %{
          id: pos_integer(),
          url: String.t(),
          host: String.t(),
          forge: String.t(),
          handle: String.t(),
          repo: String.t() | nil,
          label: String.t() | nil
        }

  @spec limit() :: pos_integer()
  def limit, do: @limit

  @spec label_max() :: pos_integer()
  def label_max, do: @label_max

  @spec validate(map()) ::
          {:ok, SourceLink.t(), String.t() | nil} | {:error, {:invalid, [{atom(), String.t()}]}}
  def validate(attributes) do
    link = SourceLink.parse(Map.get(attributes, :url), Map.get(attributes, :forge))

    label =
      FormText.check(Map.get(attributes, :label), :line, max: @label_max, label: "the label")

    case {link, label} do
      {{:ok, link}, {:ok, label}} ->
        {:ok, link, FormText.blank_to_nil(label)}

      _invalid ->
        {:error,
         {:invalid,
          for({field, {:error, message}} <- [url: link, label: label], do: {field, message})}}
    end
  end

  @spec check_room(non_neg_integer()) :: :ok | {:error, {:invalid, [{atom(), String.t()}]}}
  def check_room(count) when count < @limit, do: :ok

  def check_room(_count),
    do: {:error, {:invalid, [url: "You can list up to #{@limit} source links."]}}

  @spec path(t() | SourceLink.t()) :: String.t()
  def path(%{host: host, handle: handle, repo: nil}), do: "#{host}/#{handle}"
  def path(%{host: host, handle: handle, repo: repo}), do: "#{host}/#{handle}/#{repo}"
end
