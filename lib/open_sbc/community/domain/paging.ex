defmodule OpenSbc.Community.Domain.Paging do
  @moduledoc false

  @spec offset(pos_integer(), pos_integer()) :: non_neg_integer()
  def offset(page, per_page), do: (page - 1) * per_page

  @spec split([term()], pos_integer()) :: {[term()], boolean()}
  def split(rows, per_page), do: {Enum.take(rows, per_page), length(rows) > per_page}
end
