defmodule OpenSbcWeb.PeopleHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.ProfileComponents

  alias OpenSbc.Profiles.Domain.{PeopleFilters, Person}

  embed_templates "people_html/*"

  def summary(total, ""), do: "#{total} #{members(total)}"
  def summary(1, query), do: "1 member matches ‘#{query}’"
  def summary(total, query), do: "#{total} members match ‘#{query}’"

  defp members(1), do: "member"
  defp members(_total), do: "members"
end
