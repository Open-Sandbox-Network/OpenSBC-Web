defmodule OpenSbcWeb.TwoFactorHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AccountComponents

  embed_templates "two_factor_html/*"

  def codes_download_href(codes) do
    text = Enum.join(codes, "\n") <> "\n"
    "data:text/plain;charset=utf-8," <> URI.encode(text, &URI.char_unreserved?/1)
  end
end
