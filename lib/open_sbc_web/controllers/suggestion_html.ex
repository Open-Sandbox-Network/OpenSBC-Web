defmodule OpenSbcWeb.SuggestionHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.CommunityComponents

  alias OpenSbc.Community.Domain.Suggestion
  alias OpenSbcWeb.SandboxComponents

  embed_templates "suggestion_html/*"
end
