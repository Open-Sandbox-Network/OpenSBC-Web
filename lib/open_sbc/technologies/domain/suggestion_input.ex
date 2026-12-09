defmodule OpenSbc.Technologies.Domain.SuggestionInput do
  @moduledoc false

  alias OpenSbc.Technologies.Domain.{Category, FormInput, Technology, TechnologySlug}

  @name_max_length 80
  @note_max_length 500
  @cooldown_seconds 300

  defstruct [:technology_id, :category_id, :source_url, proposed_name: "", note: ""]

  @type t :: %__MODULE__{
          technology_id: pos_integer() | nil,
          category_id: pos_integer() | nil,
          proposed_name: String.t(),
          note: String.t(),
          source_url: String.t() | nil
        }

  @type target :: {:existing, Technology.t()} | {:proposed, String.t(), String.t()}
  @type errors :: [{atom(), String.t()}]

  @spec parse(map()) :: {:ok, t()} | {:error, {:invalid, errors()}}
  def parse(params) when is_map(params) do
    fields = [
      technology_id: read_id(params["technology_id"], "Choose a technology from the list."),
      category_id: read_id(params["category_id"], "Choose a category from the list."),
      proposed_name:
        read_text(
          params["proposed_name"],
          @name_max_length,
          "Use #{@name_max_length} characters or fewer for the name."
        ),
      note:
        read_text(
          params["note"],
          @note_max_length,
          "Use #{@note_max_length} characters or fewer for the note."
        ),
      source_url: read_web_address(params["source_url"])
    ]

    case for({field, {:error, message}} <- fields, do: {field, message}) do
      [] -> {:ok, struct(__MODULE__, for({field, {:ok, value}} <- fields, do: {field, value}))}
      errors -> {:error, {:invalid, errors}}
    end
  end

  @spec target(t(), Technology.t() | nil, Category.t() | nil) ::
          {:ok, target()} | {:error, {:invalid, errors()}}
  def target(_input, %Technology{} = technology, _category), do: {:ok, {:existing, technology}}

  def target(%__MODULE__{proposed_name: ""}, nil, _category) do
    {:error,
     {:invalid,
      [technology_id: "Choose a technology from the list, or enter the name of a new one."]}}
  end

  def target(%__MODULE__{}, nil, nil),
    do: {:error, {:invalid, [category_id: "Choose a category for the new technology."]}}

  def target(%__MODULE__{proposed_name: name}, nil, %Category{}),
    do: {:ok, {:proposed, name, TechnologySlug.from_name(name)}}

  @spec cooling_down?(DateTime.t() | nil, DateTime.t()) :: boolean()
  def cooling_down?(nil, _now), do: false
  def cooling_down?(latest, now), do: DateTime.diff(now, latest, :second) < @cooldown_seconds

  defp read_id(value, message) do
    case FormInput.positive_integer(value) do
      {:ok, id} -> {:ok, id}
      :none -> {:ok, nil}
      :error -> {:error, message}
    end
  end

  defp read_text(value, max_length, message) do
    case FormInput.read_line(value, max_length) do
      {:ok, text} -> {:ok, text}
      {:error, :too_long} -> {:error, message}
    end
  end

  defp read_web_address(value) do
    case FormInput.web_address(value) do
      {:ok, address} ->
        {:ok, address}

      {:error, :invalid} ->
        {:error, "Enter a full web address that starts with https:// or http://."}
    end
  end
end
