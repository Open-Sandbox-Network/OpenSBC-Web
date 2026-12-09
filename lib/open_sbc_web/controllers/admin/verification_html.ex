defmodule OpenSbcWeb.Admin.VerificationHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  embed_templates "verification_html/*"

  def method_label("dns"), do: "DNS record"
  def method_label("file"), do: "File"
  def method_label(_method), do: "None"
end
