defmodule OpenSbcWeb.RecordSignHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AccountComponents, only: [form_alert: 1]

  alias OpenSbc.Records.Domain.Entry

  embed_templates "record_sign_html/*"
end
