defmodule OpenSbc.Technologies.Application.RemoveTechnology do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Technologies.Application.{StackManagement, StackRepository}
  alias OpenSbc.Technologies.Domain.FormInput

  @spec call(Viewer.t() | nil, String.t(), term()) ::
          {:ok, StackRepository.removed()} | {:error, :not_found | :forbidden}
  def call(viewer, sandbox_slug, raw_assignment_id) do
    with {:ok, sandbox} <- StackManagement.open(sandbox_slug, viewer),
         {:ok, assignment_id} <- assignment_id(raw_assignment_id),
         {:ok, removed} <- StackRepository.impl().detach(sandbox.id, assignment_id) do
      StackManagement.record(
        viewer,
        sandbox,
        "remove_technology",
        removed.technology_id,
        details(removed)
      )

      {:ok, removed}
    end
  end

  defp assignment_id(raw_assignment_id) do
    case FormInput.positive_integer(raw_assignment_id) do
      {:ok, id} -> {:ok, id}
      _missing -> {:error, :not_found}
    end
  end

  defp details(%{technology_name: name, category_name: nil}), do: name
  defp details(%{technology_name: name, category_name: category}), do: "#{name} as #{category}"
end
