defmodule OpenSbcWeb.ReviewHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.ReviewComponents

  alias OpenSbc.Reviews.Domain.ReviewFilter

  embed_templates "review_html/*"
end
