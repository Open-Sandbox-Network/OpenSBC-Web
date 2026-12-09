defmodule OpenSbcWeb.RecordHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.RecordComponents

  embed_templates "record_html/*"
end
