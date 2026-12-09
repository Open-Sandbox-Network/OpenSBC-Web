defmodule OpenSbcWeb.Layouts do
  @moduledoc false

  use OpenSbcWeb, :html

  embed_templates "layouts/*"

  @sections [
    {:index, "Index", "/index"},
    {:leaderboard, "Leaderboard", "/index/leaderboard"},
    {:technologies, "Technologies", "/technologies"},
    {:people, "People", "/people"},
    {:records, "Records", "/records"},
    {:platform, "Platform", "/platform"},
    {:news, "News", "/news"},
    {:community, "Community", "/community"}
  ]

  def sections, do: @sections

  def script_path(script) when script in ["live", "passkeys"],
    do: Phoenix.VerifiedRoutes.static_path(OpenSbcWeb.Endpoint, "/assets/js/#{script}.js")

  def has_flash?(nil), do: false

  def has_flash?(flash),
    do: Phoenix.Flash.get(flash, :info) != nil or Phoenix.Flash.get(flash, :error) != nil

  def page_title(assigns) do
    case assigns[:page_title] do
      nil -> "OpenSBC"
      title -> "#{title} · OpenSBC"
    end
  end

  def default_description do
    "OpenSBC is a free, open-source platform for running a sandbox community, " <>
      "and home of the Index of sandbox communities and Roblox alternatives."
  end

  def community_link(key),
    do: Application.fetch_env!(:open_sbc, :community) |> Keyword.fetch!(key)

  attr :viewer, :any, default: nil
  attr :flash, :map, default: nil

  def page_notices(assigns) do
    ~H"""
    <div
      :if={@viewer && OpenSbc.Accounts.Domain.Viewer.needs_email?(@viewer)}
      class="container flash-container"
    >
      <.notice icon="mail">
        <p>
          Add an email address so you can recover your account if you lose your password.
          <a href={~p"/settings/security" <> "#email"}>Add an email</a>
        </p>
      </.notice>
    </div>
    <div :if={has_flash?(@flash)} class="container flash-container">
      <.flash_messages flash={@flash} />
    </div>
    """
  end

  attr :theme, :string, default: nil
  attr :return_to, :string, required: true

  def theme_toggle(assigns) do
    ~H"""
    <form action={~p"/theme"} method="post" class="theme-toggle">
      <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
      <input type="hidden" name="return_to" value={@return_to} />
      <button
        type="submit"
        name="theme"
        value="dark"
        class="icon-button theme-toggle__to-dark"
        title="Use the dark theme"
      >
        <.icon name="moon" label="Use the dark theme" />
      </button>
      <button
        type="submit"
        name="theme"
        value="light"
        class="icon-button theme-toggle__to-light"
        title="Use the light theme"
      >
        <.icon name="sun" label="Use the light theme" />
      </button>
    </form>
    """
  end

  attr :viewer, :map, default: nil

  def account_menu(assigns) do
    ~H"""
    <details :if={@viewer} class="site-menu">
      <summary class="icon-button" aria-label="Your account">
        <.avatar
          name={OpenSbc.Accounts.Domain.Viewer.name(@viewer)}
          src={OpenSbcWeb.MediaUrls.url(@viewer.avatar_file)}
          size="small"
        />
      </summary>
      <div class="site-menu__panel">
        <p class="site-menu__label">Signed in as <strong>{@viewer.username}</strong></p>
        <a href={~p"/users/#{@viewer.username}"}>Your profile</a>
        <a href={~p"/manage"}>Your sandboxes</a>
        <a href={~p"/settings"}>Settings</a>
        <a :if={OpenSbc.Accounts.Domain.Viewer.staff?(@viewer)} href={~p"/admin"}>Administration</a>
        <hr />
        <form action={~p"/sign-out"} method="post">
          <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
          <input type="hidden" name="_method" value="delete" />
          <button type="submit">Sign out</button>
        </form>
      </div>
    </details>
    <div :if={!@viewer} class="cluster cluster--tight">
      <.link_button href={~p"/sign-in"} variant="quiet">Sign in</.link_button>
      <.link_button href={~p"/sign-up"} variant="primary">Join</.link_button>
    </div>
    """
  end
end
