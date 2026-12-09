defmodule OpenSbc.Community.Application.Admin.AdminContentReader do
  @moduledoc false

  @callback updates(offset :: non_neg_integer(), limit :: pos_integer()) :: [map()]
  @callback jobs(offset :: non_neg_integer(), limit :: pos_integer()) :: [map()]
  @callback activity(offset :: non_neg_integer(), limit :: pos_integer()) :: [map()]

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
