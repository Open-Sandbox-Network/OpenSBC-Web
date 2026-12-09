defmodule OpenSbcWeb.Admin.OwnerContentHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  embed_templates "owner_content_html/*"

  def view_options do
    [
      {"updates", "Updates"},
      {"jobs", "Jobs"},
      {"reviews", "Reviews"},
      {"activity", "Owner activity"}
    ]
  end

  def view_params("updates"), do: %{}
  def view_params(view), do: %{"view" => view}
end
