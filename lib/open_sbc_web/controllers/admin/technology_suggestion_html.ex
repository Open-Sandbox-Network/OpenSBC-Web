defmodule OpenSbcWeb.Admin.TechnologySuggestionHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  embed_templates "technology_suggestion_html/*"

  def status_options do
    [{"pending", "Pending"}, {"approved", "Approved"}, {"declined", "Declined"}, {"all", "All"}]
  end

  def status_params("pending"), do: %{}
  def status_params(status), do: %{"status" => status}

  def new_technology?(suggestion),
    do: is_nil(suggestion.technology) and is_nil(suggestion.slug_match)

  def subject(%{technology: name}) when is_binary(name), do: name
  def subject(%{proposed_name: name}) when is_binary(name), do: name
  def subject(_suggestion), do: "Unnamed technology"
end
