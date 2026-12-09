defmodule OpenSbcWeb.Admin.TechnologyHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  embed_templates "technology_html/*"

  attr :form, Phoenix.HTML.Form, required: true
  attr :groups, :list, required: true
  attr :selected, :list, required: true
  attr :errors, :list, required: true

  def technology_fields(assigns) do
    ~H"""
    <.input field={@form[:name]} label="Name" maxlength="80" required />
    <.input
      type="file"
      name="technology[icon]"
      id="technology_icon"
      label="Icon"
      accept="image/png"
      hint="PNG of at most 64 by 64 pixels and 64 KB. An empty field keeps the current icon."
      errors={errors_for(@errors, :icon)}
      optional
    />
    <.category_choices
      name="technology[category_ids][]"
      legend="Usual categories"
      groups={@groups}
      selected={@selected}
      errors={errors_for(@errors, :category_ids)}
    />
    """
  end
end
