defmodule OpenSbcWeb.Admin.DashboardHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  embed_templates "dashboard_html/*"
end
