defmodule OpenSbcWeb.Admin.ClaimHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  alias OpenSbc.Directory.Domain.Admin.ClaimDecision

  embed_templates "claim_html/*"

  def status_options, do: ClaimDecision.status_options()

  def status_params("pending"), do: %{}
  def status_params(status), do: %{"status" => status}
end
