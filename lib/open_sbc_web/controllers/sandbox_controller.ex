defmodule OpenSbcWeb.SandboxController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Community.Application.Comments.ListSandboxComments
  alias OpenSbc.Directory.Application.{FetchSandboxOverview, FetchSandboxSummary}
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Monitoring.Application.FetchSiteStatus
  alias OpenSbc.Policies.Application.ShowPolicies
  alias OpenSbcWeb.MediaUrls

  def show(conn, %{"slug" => slug} = params) do
    case FetchSandboxSummary.call(slug, conn.assigns.viewer) do
      {:ok, sandbox} -> render_show(conn, sandbox, page: page_number(params))
      {:error, :not_found} -> not_found(conn)
    end
  end

  @spec render_show(Plug.Conn.t(), SandboxSummary.t(), keyword()) :: Plug.Conn.t()
  def render_show(conn, %SandboxSummary{} = sandbox, options \\ []) do
    viewer = conn.assigns.viewer
    {:ok, overview} = FetchSandboxOverview.call(sandbox, viewer)
    {:ok, comments} = ListSandboxComments.call(sandbox, viewer, Keyword.get(options, :page, 1))

    conn
    |> assign(:captcha, viewer != nil)
    |> put_page(
      page_title: sandbox.name,
      page_description: page_description(sandbox),
      section: :index,
      canonical_path: ~p"/sandboxes/#{sandbox.slug}",
      og_image: MediaUrls.absolute_url(sandbox.banner_file || sandbox.icon_file),
      og_type: "article"
    )
    |> put_view(html: OpenSbcWeb.SandboxHTML)
    |> render(:show,
      sandbox: sandbox,
      overview: overview,
      comments: comments,
      site_status: site_status(sandbox),
      policy_changes: ShowPolicies.recent_changes(sandbox.id, DateTime.utc_now()),
      comment_form: Keyword.get_lazy(options, :comment_form, fn -> form_for(%{}, "comment") end),
      comment_error: Keyword.get(options, :comment_error),
      source_link_form:
        Keyword.get_lazy(options, :source_link_form, fn -> form_for(%{}, "source_link") end)
    )
  end

  defp site_status(%SandboxSummary{shut_down_on: %Date{}}), do: nil

  defp site_status(%SandboxSummary{website_url: url} = sandbox) when is_binary(url) and url != "",
    do: FetchSiteStatus.call(sandbox.id, Date.utc_today())

  defp site_status(%SandboxSummary{}), do: nil

  defp page_description(%SandboxSummary{description: description, name: name})
       when is_binary(description) do
    case description |> String.replace(~r/\s+/u, " ") |> String.trim() do
      "" -> fallback_description(name)
      text when byte_size(text) <= 160 -> text
      text -> String.slice(text, 0, 157) <> "…"
    end
  end

  defp page_description(%SandboxSummary{name: name}), do: fallback_description(name)

  defp fallback_description(name),
    do: "#{name} on the OpenSBC Index."
end
