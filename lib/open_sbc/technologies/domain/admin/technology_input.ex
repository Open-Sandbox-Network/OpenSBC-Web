defmodule OpenSbc.Technologies.Domain.Admin.TechnologyInput do
  @moduledoc false

  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Site.Domain.Admin.Input
  alias OpenSbc.Technologies.Domain.TechnologySlug

  @name_max 80

  @type attrs :: %{name: String.t(), slug: String.t(), category_ids: [pos_integer()]}

  @spec parse(map(), [pos_integer()]) ::
          {:ok, attrs()} | {:error, {:invalid, [{atom(), String.t()}]}}
  def parse(params, known_category_ids) when is_map(params) do
    name = Text.line(Map.get(params, "name"))
    category_ids = category_ids(Map.get(params, "category_ids"))
    errors = name_errors(name) ++ category_errors(category_ids, known_category_ids)

    case errors do
      [] -> {:ok, %{name: name, slug: TechnologySlug.from_name(name), category_ids: category_ids}}
      _errors -> {:error, {:invalid, errors}}
    end
  end

  @spec slug_taken_error() :: {:error, {:invalid, [{:name, String.t()}]}}
  def slug_taken_error do
    {:error,
     {:invalid, [name: "Another technology already uses this name or one that reads the same."]}}
  end

  defp name_errors(""), do: [name: "Enter a name."]

  defp name_errors(name) do
    if Text.too_long?(name, @name_max),
      do: [name: Text.too_long_message(@name_max)],
      else: []
  end

  defp category_errors(:invalid, _known), do: [category_ids: "Choose categories from the list."]

  defp category_errors(ids, known) do
    if Enum.all?(ids, &(&1 in known)),
      do: [],
      else: [category_ids: "Choose categories from the list."]
  end

  defp category_ids(nil), do: []

  defp category_ids(values) when is_list(values) do
    parsed = values |> Enum.reject(&(&1 == "")) |> Enum.map(&Input.id/1)

    if Enum.all?(parsed, &match?({:ok, _id}, &1)),
      do: parsed |> Enum.map(fn {:ok, id} -> id end) |> Enum.uniq(),
      else: :invalid
  end

  defp category_ids(_values), do: :invalid
end
