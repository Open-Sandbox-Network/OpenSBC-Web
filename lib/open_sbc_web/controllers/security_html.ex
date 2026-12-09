defmodule OpenSbcWeb.SecurityHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AccountComponents

  alias OpenSbc.Accounts.Domain.SecurityOverview

  embed_templates "security_html/*"

  def email_label(%SecurityOverview{email: nil}), do: "Email address"
  def email_label(%SecurityOverview{}), do: "New email address"
end
