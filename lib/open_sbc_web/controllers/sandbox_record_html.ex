defmodule OpenSbcWeb.SandboxRecordHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.RecordComponents

  alias OpenSbcWeb.SandboxComponents

  embed_templates "sandbox_record_html/*"
end
