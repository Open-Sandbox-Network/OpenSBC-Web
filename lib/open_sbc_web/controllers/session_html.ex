defmodule OpenSbcWeb.SessionHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AccountComponents

  embed_templates "session_html/*"
end
