defmodule OpenSbcWeb.SupportHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  embed_templates "support_html/*"

  def ticket_status("resolved"), do: "Resolved"
  def ticket_status(_status), do: "Open"
end
