defmodule OpenSbcWeb.PasswordResetHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AccountComponents

  embed_templates "password_reset_html/*"
end
