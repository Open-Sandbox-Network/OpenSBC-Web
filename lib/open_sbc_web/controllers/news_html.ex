defmodule OpenSbcWeb.NewsHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbcWeb.Markdown

  embed_templates "news_html/*"
end
