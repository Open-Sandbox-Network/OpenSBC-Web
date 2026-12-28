defmodule OpenSbcWeb.Admin.PromotionHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  embed_templates("promotion_html/*")

  def target_path(%{target_type: "sandbox", sandbox_slug: slug}), do: ~p"/sandboxes/#{slug}"
  def target_path(%{target_type: "job", target_id: id}), do: ~p"/jobs/#{id}"

  def target_path(%{target_type: "update", sandbox_slug: slug, target_id: id}),
    do: ~p"/sandboxes/#{slug}/updates/#{id}"

  def target_path(_campaign), do: nil

  attr(:ad, :map, required: true)
  attr(:action, :string, required: true)
  attr(:editing, :boolean, default: false)

  def house_ad_form(assigns) do
    ~H"""
    <form action={@action} method="post" class="form">
      <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
      <input :if={@editing} type="hidden" name="_method" value="put" />
      <label>
        Title <input class="input" name="ad[title]" value={@ad.title} maxlength="200" required />
      </label>
      <label>
        Local link path
        <input class="input" name="ad[path]" value={@ad.path} maxlength="500" required />
      </label>
      <label>
        Placement
        <select class="input" name="ad[surface]">
          <option value="home" selected={@ad.surface == "home"}>Home</option>
          <option value="jobs" selected={@ad.surface == "jobs"}>Jobs</option>
        </select>
      </label>
      <label>
        Position
        <input
          class="input"
          type="number"
          name="ad[position]"
          value={@ad.position}
          min="0"
          max="999"
          required
        />
      </label>
      <input type="hidden" name="ad[active]" value="false" />
      <label class="choice">
        <input type="checkbox" name="ad[active]" value="true" checked={@ad.active} />
        <span>Active during the house-ad schedule</span>
      </label>
      <.button type="submit">{if @editing, do: "Save promotion", else: "Add promotion"}</.button>
    </form>
    """
  end
end
