defmodule OpenSbcWeb.Admin.BannerHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  alias OpenSbc.Site.Domain.Admin.BannerInput

  embed_templates "banner_html/*"

  def level_options, do: BannerInput.level_options()

  def level_label("warning"), do: "Warning"
  def level_label("critical"), do: "Critical"
  def level_label(_level), do: "Information"

  def level_tone("warning"), do: "warning"
  def level_tone("critical"), do: "danger"
  def level_tone(_level), do: "accent"

  attr :banner, :map, required: true

  def banner_preview(assigns) do
    ~H"""
    <div
      class={[
        "site-banner admin-banner-preview",
        @banner.level != "info" && "site-banner--#{@banner.level}"
      ]}
      role="presentation"
    >
      {@banner.message}
      <a :if={link = web_link(@banner.link_url)} href={link} rel="noopener">
        {@banner.link_label || "Read more"}
      </a>
    </div>
    """
  end
end
