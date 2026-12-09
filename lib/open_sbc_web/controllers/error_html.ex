defmodule OpenSbcWeb.ErrorHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  def render("404.html", assigns) do
    ~H"""
    <div class="container container--prose error-page">
      <.page_header
        title="We could not find that page"
        lede="The address may be mistyped, or the page has moved."
      />
      <div class="cluster">
        <.link_button href={~p"/index"} variant="primary">Browse the Index</.link_button>
        <.link_button href={~p"/"}>Go to the home page</.link_button>
      </div>
    </div>
    """
  end

  def render("403.html", assigns) do
    ~H"""
    <div class="container container--prose error-page">
      <.page_header
        title="You cannot open this page"
        lede="Your account does not have access to it. Sign in with another account or go back."
      />
      <.link_button href={~p"/"}>Go to the home page</.link_button>
    </div>
    """
  end

  def render(_template, assigns) do
    ~H"""
    <div class="container container--prose error-page">
      <.page_header
        title="Something went wrong on our side"
        lede="Try again in a moment. If it keeps happening, tell us on Discord."
      />
      <.link_button href={~p"/"}>Go to the home page</.link_button>
    </div>
    """
  end
end
