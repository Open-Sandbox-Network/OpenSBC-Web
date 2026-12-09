defmodule OpenSbc.Technologies.Application.StackRepository do
  @moduledoc false

  alias OpenSbc.Technologies.Domain.{Category, StackEntry}

  @type removed :: %{
          technology_id: pos_integer(),
          technology_name: String.t(),
          category_name: String.t() | nil
        }

  @type import_entry :: %{name: String.t(), slug: String.t(), category_id: pos_integer()}

  @type import_result :: %{
          attached: non_neg_integer(),
          already_listed: non_neg_integer(),
          created: non_neg_integer(),
          skipped: [String.t()]
        }

  @callback entries(sandbox_id :: pos_integer()) :: [StackEntry.t()]
  @callback labels(sandbox_id :: pos_integer()) :: [{Category.t(), String.t()}]
  @callback listed?(sandbox_id :: pos_integer(), technology_id :: pos_integer()) :: boolean()
  @callback attach(
              sandbox_id :: pos_integer(),
              technology_id :: pos_integer(),
              category_id :: pos_integer() | nil,
              actor_id :: pos_integer()
            ) :: :attached | :already_listed
  @callback detach(sandbox_id :: pos_integer(), assignment_id :: pos_integer()) ::
              {:ok, removed()} | {:error, :not_found}
  @callback put_label(
              sandbox_id :: pos_integer(),
              category_id :: pos_integer(),
              label :: String.t() | nil
            ) :: :ok
  @callback import_entries(
              sandbox_id :: pos_integer(),
              entries :: [import_entry()],
              actor_id :: pos_integer(),
              create_missing :: boolean()
            ) :: {:ok, import_result()}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
