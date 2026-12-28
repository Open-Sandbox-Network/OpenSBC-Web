defmodule OpenSbcWeb.DirectoryLive do
  @moduledoc false

  use OpenSbcWeb, :live_view

  import OpenSbcWeb.DirectoryComponents

  alias OpenSbc.Advertising.Application.Promotions
  alias OpenSbc.Directory.Application.SearchDirectory
  alias OpenSbc.Directory.Domain.DirectoryQuery
  alias OpenSbc.FeatureFlags.Application.FeatureFlags
  alias OpenSbc.Site.Application.ShowActiveBanner

  @sort_options [
    {"Most reviewed", "reviews"},
    {"Highest rated", "rating"},
    {"Name", "name"},
    {"Newest", "newest"}
  ]

  @dimension_options [{"3D", "3d"}, {"2D", "2d"}]

  @status_options [
    {"Online", "online"},
    {"In development", "development"},
    {"Offline", "offline"},
    {"Shut down", "shut-down"}
  ]

  @platform_options [
    {"Windows", "windows"},
    {"macOS", "macos"},
    {"Linux", "linux"},
    {"Browser", "browser"},
    {"Android", "android"}
  ]

  @access_options [
    {"Open", "open"},
    {"Beta", "beta"},
    {"Alpha", "alpha"},
    {"Closed sign-ups", "closed-sign-ups"}
  ]

  @impl true
  def mount(_params, session, socket) do
    {:ok,
     assign(socket,
       tracking_visitor:
         Map.get(session, "promotion_tracking_visitor") ||
           Map.get(session, :promotion_tracking_visitor),
       section: :index,
       site_banner: ShowActiveBanner.call(),
       support_portal_available: FeatureFlags.enabled?("support_portal"),
       page_title: "Index",
       page_description:
         "Sandbox communities and Roblox alternatives, rated and reviewed by players.",
       canonical_path: "/index",
       sort_options: @sort_options,
       dimension_options: @dimension_options,
       status_options: @status_options,
       platform_options: @platform_options,
       access_options: @access_options
     )}
  end

  @impl true
  def handle_params(params, uri, socket) do
    {:ok, result} = SearchDirectory.call(params)

    sponsored_entries =
      if DirectoryQuery.filtered?(result.query) do
        []
      else
        Promotions.featured_sandboxes()
      end

    sponsored_ids = MapSet.new(sponsored_entries, & &1.entry.id)
    entries = Enum.reject(result.entries, &MapSet.member?(sponsored_ids, &1.id))

    {:noreply,
     assign(socket,
       query: result.query,
       entries: entries,
       sponsored_entries: sponsored_entries,
       total: result.total,
       has_more: result.has_more,
       technologies: result.technologies,
       current_path: request_path(uri)
     )}
  end

  @impl true
  def handle_event("filter", params, socket) when is_map(params) do
    query = params |> DirectoryQuery.from_params() |> DirectoryQuery.first_page()

    {:noreply,
     push_patch(socket, to: index_path(query), replace: Map.get(params, "_target") == ["q"])}
  end

  defp request_path(uri) do
    case URI.parse(uri) do
      %URI{path: path, query: query} when is_binary(query) and query != "" ->
        (path || "/index") <> "?" <> query

      %URI{path: path} ->
        path || "/index"
    end
  end

  defp more_path(query), do: query |> DirectoryQuery.next_page() |> index_path()

  defp filtered?(query), do: DirectoryQuery.filtered?(query)

  defp results_heading(0), do: "No sandboxes"
  defp results_heading(total), do: count_label(total, "sandbox", "sandboxes")
end
