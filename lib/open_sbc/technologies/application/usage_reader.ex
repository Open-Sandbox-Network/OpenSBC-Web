defmodule OpenSbc.Technologies.Application.UsageReader do
  @moduledoc false

  alias OpenSbc.Technologies.Domain.{TechnologyUsage, UsageRow}

  @callback published_usage() :: [UsageRow.t()]
  @callback usage_around(technology_id :: pos_integer()) :: [UsageRow.t()]
  @callback labels_around(technology_id :: pos_integer()) :: [TechnologyUsage.category_label()]
  @callback published_sandbox_count() :: non_neg_integer()
  @callback covered_sandbox_count() :: non_neg_integer()

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
