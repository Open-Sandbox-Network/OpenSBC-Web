defmodule OpenSbcWeb.SandboxComponents do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbcWeb.MediaUrls

  @tabs [
    {:overview, "Overview", ""},
    {:reviews, "Reviews", "/reviews"},
    {:updates, "Updates", "/updates"},
    {:jobs, "Jobs", "/jobs"},
    {:technologies, "Technologies", "/technologies"},
    {:records, "Records", "/records"},
    {:suggestions, "Suggestions", "/suggestions"}
  ]

  attr :sandbox, SandboxSummary, required: true
  attr :current, :atom, required: true, values: Enum.map(@tabs, &elem(&1, 0))
  slot :inner_block, required: true
  slot :aside

  def sandbox_shell(assigns) do
    assigns = assign(assigns, :tabs, @tabs)

    ~H"""
    <article class="sandbox-page">
      <header class="sandbox-hero">
        <div
          class={["sandbox-hero__banner", !@sandbox.banner_file && "sandbox-hero__banner--empty"]}
          style={
            @sandbox.banner_file && "background-image: url(#{MediaUrls.url(@sandbox.banner_file)})"
          }
        >
        </div>
        <div class="container sandbox-hero__inner">
          <.platform_icon name={@sandbox.name} src={MediaUrls.url(@sandbox.icon_file)} size="large" />
          <div class="sandbox-hero__heading stack stack--tight">
            <div class="cluster cluster--tight">
              <.badge :if={@sandbox.verified} tone="accent">
                <.icon name="shield" class="icon--small" /> Verified
              </.badge>
              <.access_stage :if={@sandbox.access_stage != "Open"} stage={@sandbox.access_stage} />
              <.badge :if={@sandbox.notice == "featured"} tone="positive">Featured</.badge>
              <.badge :if={!@sandbox.published} tone="danger">Hidden</.badge>
              <.badge :if={@sandbox.shut_down_on} tone="danger">Shut down</.badge>
            </div>
            <h1 class="sandbox-hero__name">{@sandbox.name}</h1>
            <div class="cluster">
              <.stars
                :if={@sandbox.rating_count > 0}
                value={@sandbox.average_rating}
                count={@sandbox.rating_count}
              />
              <span :if={@sandbox.rating_count == 0} class="subtle">No ratings yet</span>
              <span class="subtle">{@sandbox.dimension}</span>
            </div>
          </div>
          <div class="sandbox-hero__actions cluster">
            <.link_button
              :if={@sandbox.website_url}
              href={@sandbox.website_url}
              variant="primary"
              rel="noopener nofollow"
            >
              Visit website <.icon name="external" class="icon--small" />
            </.link_button>
            <.link_button
              :if={@sandbox.discord_invite}
              href={"https://discord.gg/" <> @sandbox.discord_invite}
              rel="noopener nofollow"
            >
              <.icon name="discord" class="icon--small" /> Discord
            </.link_button>
            <.link_button
              :if={!@sandbox.discord_invite && @sandbox.community_url}
              href={@sandbox.community_url}
              rel="noopener nofollow"
            >
              <.icon name="users" class="icon--small" /> Community
            </.link_button>
            <.link_button
              :if={SandboxSummary.can_manage?(@sandbox)}
              href={~p"/manage/#{@sandbox.slug}"}
            >
              <.icon name="settings" class="icon--small" /> Manage
            </.link_button>
          </div>
        </div>
      </header>

      <div class="container">
        <.notice
          :if={@sandbox.notice in ["caution", "critical"] and @sandbox.community_notice}
          tone={notice_tone(@sandbox.notice)}
          icon="alert"
          class="sandbox-page__notice"
        >
          <p><strong>Community notice.</strong> {@sandbox.community_notice}</p>
        </.notice>

        <nav class="tabs" aria-label="Sandbox sections">
          <a
            :for={{key, label, suffix} <- @tabs}
            href={"/sandboxes/" <> @sandbox.slug <> suffix}
            aria-current={key == @current && "page"}
          >
            {label}
            <span :if={tab_count(@sandbox, key)} class="tabs__count">{tab_count(@sandbox, key)}</span>
          </a>
        </nav>

        <div class={["sandbox-page__body", @aside != [] && "split"]}>
          <div class="stack stack--loose">{render_slot(@inner_block)}</div>
          <aside :if={@aside != []} class="stack">{render_slot(@aside)}</aside>
        </div>
      </div>
    </article>
    """
  end

  defp notice_tone("critical"), do: "danger"
  defp notice_tone(_notice), do: "warning"

  defp tab_count(sandbox, :reviews) when sandbox.review_count > 0, do: sandbox.review_count

  defp tab_count(sandbox, key) when key in [:updates, :jobs, :technologies, :suggestions] do
    case Map.fetch!(sandbox.counts, key) do
      0 -> nil
      count -> count
    end
  end

  defp tab_count(_sandbox, _key), do: nil
end
