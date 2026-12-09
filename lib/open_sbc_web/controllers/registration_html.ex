defmodule OpenSbcWeb.RegistrationHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AccountComponents

  embed_templates "registration_html/*"
end
