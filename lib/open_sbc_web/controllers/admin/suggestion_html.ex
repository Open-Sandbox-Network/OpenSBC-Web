defmodule OpenSbcWeb.Admin.SuggestionHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  embed_templates "suggestion_html/*"

  def status_options do
    [{"pending", "Pending"}, {"approved", "Approved"}, {"declined", "Declined"}, {"all", "All"}]
  end
end
