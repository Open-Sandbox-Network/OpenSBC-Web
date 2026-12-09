defmodule OpenSbcWeb.PageHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  @backdrop_slots 4

  embed_templates "page_html/*"

  @spec backdrop_slots([String.t()]) :: [String.t()]
  def backdrop_slots([single]), do: [single]
  def backdrop_slots(files), do: files |> Stream.cycle() |> Enum.take(@backdrop_slots)
end
