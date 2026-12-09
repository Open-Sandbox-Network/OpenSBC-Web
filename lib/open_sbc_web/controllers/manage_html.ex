defmodule OpenSbcWeb.ManageHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.ManageComponents

  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbcWeb.MediaUrls

  embed_templates "manage_html/*"

  @spec embed_snippet(SandboxSummary.t()) :: String.t()
  def embed_snippet(%SandboxSummary{} = sandbox) do
    source = url(~p"/embed/reviews/#{sandbox.id}?theme=light&limit=3")

    title =
      ("Reviews of " <> sandbox.name)
      |> Phoenix.HTML.html_escape()
      |> Phoenix.HTML.safe_to_string()

    ~s(<iframe src="#{source}" title="#{title}" width="100%" height="420" style="border:0" loading="lazy"></iframe>)
  end

  @spec rating(SandboxSummary.t()) :: String.t()
  def rating(%SandboxSummary{rating_count: 0}), do: "None yet"

  def rating(%SandboxSummary{average_rating: average}),
    do: :erlang.float_to_binary(average * 1.0, decimals: 1)
end
