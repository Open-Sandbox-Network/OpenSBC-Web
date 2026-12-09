defmodule OpenSbcWeb.AccountDeletionHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AccountComponents

  alias OpenSbc.Accounts.Domain.Viewer

  embed_templates "account_deletion_html/*"

  def owner?(viewer), do: Viewer.owner?(viewer)
end
