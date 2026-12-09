defmodule OpenSbcWeb.ManageHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.ManageComponents
  import OpenSbcWeb.MonitoringComponents, only: [state_label: 1, percentage: 1]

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

  @spec status_badge_snippet(SandboxSummary.t()) :: String.t()
  def status_badge_snippet(%SandboxSummary{} = sandbox) do
    ~s(<a href="#{url(~p"/sandboxes/#{sandbox.slug}")}"><img src="#{url(~p"/embed/status/#{sandbox.id}")}" alt="Website status on the OpenSBC Index" height="20"></a>)
  end

  @spec policy_hint(map()) :: String.t()
  def policy_hint(%{latest: %{captured_at: at}}),
    do: "Last saved #{Calendar.strftime(at, "%-d %b %Y")}."

  def policy_hint(%{source: %{status: :not_found}}), do: "Not found yet."
  def policy_hint(_policy), do: "Not checked yet."

  @spec rating(SandboxSummary.t()) :: String.t()
  def rating(%SandboxSummary{rating_count: 0}), do: "None yet"

  def rating(%SandboxSummary{average_rating: average}),
    do: :erlang.float_to_binary(average * 1.0, decimals: 1)
end
