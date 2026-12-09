defmodule OpenSbcWeb.SandboxHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.DirectoryComponents
  import OpenSbcWeb.MonitoringComponents

  alias OpenSbc.Directory.Domain.{CommentRules, SandboxOverview, SandboxSummary, SourceLinkRules}

  embed_templates "sandbox_html/*"

  @spec structured_data(SandboxSummary.t()) :: Phoenix.HTML.safe()
  def structured_data(%SandboxSummary{} = sandbox) do
    canonical_url = OpenSbcWeb.Endpoint.url() <> ~p"/sandboxes/#{sandbox.slug}"

    data =
      %{
        "@context" => "https://schema.org",
        "@type" => "SoftwareApplication",
        "name" => sandbox.name,
        "applicationCategory" => "GameApplication",
        "url" => sandbox.website_url || canonical_url
      }
      |> put_present("description", sandbox.description)
      |> put_rating(sandbox)

    json_ld(data)
  end

  @spec comment_limit() :: pos_integer()
  def comment_limit, do: CommentRules.max_length()

  @spec source_link_limit() :: pos_integer()
  def source_link_limit, do: SourceLinkRules.max_links()

  @spec source_link_room?(SandboxOverview.t()) :: boolean()
  def source_link_room?(%SandboxOverview{source_links: links}),
    do: length(links) < SourceLinkRules.max_links()

  defp put_present(data, _key, nil), do: data
  defp put_present(data, key, value), do: Map.put(data, key, value)

  defp put_rating(data, %SandboxSummary{rating_count: count, average_rating: average})
       when count > 0 and is_number(average) do
    Map.put(data, "aggregateRating", %{
      "@type" => "AggregateRating",
      "ratingValue" => Float.round(average * 1.0, 2),
      "ratingCount" => count,
      "bestRating" => 5,
      "worstRating" => 1
    })
  end

  defp put_rating(data, _sandbox), do: data
end
