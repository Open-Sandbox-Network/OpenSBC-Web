defmodule OpenSbcWeb.RecordHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.RecordComponents

  alias OpenSbc.Records.Domain.{Entry, RecordQuery}
  alias OpenSbcWeb.MediaUrls

  embed_templates "record_html/*"
end
