defmodule OpenSbc.Technologies.Application.LabelCategory do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Technologies.Application.{CatalogueLookup, StackManagement, StackRepository}
  alias OpenSbc.Technologies.Domain.{Category, FormInput}

  @label_max_length 80

  @type result :: %{category: Category.t(), label: String.t() | nil}

  @spec call(Viewer.t() | nil, String.t(), map()) ::
          {:ok, result()}
          | {:error, :not_found | :forbidden | {:invalid, [{atom(), String.t()}]}}
  def call(viewer, sandbox_slug, params) when is_map(params) do
    with {:ok, sandbox} <- StackManagement.open(sandbox_slug, viewer),
         {:ok, category, label} <- read(params) do
      :ok = StackRepository.impl().put_label(sandbox.id, category.id, label)
      StackManagement.record(viewer, sandbox, "label_category", nil, details(category, label))
      {:ok, %{category: category, label: label}}
    end
  end

  defp read(params) do
    category = CatalogueLookup.category(params["category_id"])
    label = FormInput.read_line(params["label"], @label_max_length)

    case {category, label} do
      {{:ok, category}, {:ok, ""}} -> {:ok, category, nil}
      {{:ok, category}, {:ok, text}} -> {:ok, category, text}
      _invalid -> {:error, {:invalid, errors(category, label)}}
    end
  end

  defp errors(category, label) do
    category_errors =
      if match?({:ok, _category}, category),
        do: [],
        else: [category_id: "Choose a category to label."]

    label_errors =
      if match?({:ok, _text}, label),
        do: [],
        else: [label: "Use #{@label_max_length} characters or fewer for the label."]

    category_errors ++ label_errors
  end

  defp details(category, nil), do: "#{category.name} cleared"
  defp details(category, label), do: "#{category.name}: #{label}"
end
