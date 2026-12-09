defmodule OpenSbcWeb.SandboxProfilesHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Profiles.Domain.SandboxProfile
  alias OpenSbcWeb.MediaUrls

  embed_templates "sandbox_profiles_html/*"

  attr :listed, :map, required: true
  attr :submitted, :map, required: true

  def sandbox_row(assigns) do
    assigns =
      assign(assigns,
        id: assigns.listed.sandbox.id,
        values: values(assigns.listed, assigns.submitted)
      )

    ~H"""
    <div class="profiles-sandbox-row">
      <div class="profiles-sandbox-row__name">
        <.platform_icon
          name={@listed.sandbox.name}
          src={MediaUrls.url(@listed.sandbox.icon_file)}
          size="small"
        />
        <span>{@listed.sandbox.name}</span>
        <.badge :if={!@listed.sandbox.published} tone="danger">Hidden</.badge>
      </div>
      <%= if @listed.sandbox.published do %>
        <.input
          type="checkbox"
          id={"sandbox-#{@id}-favourite"}
          name={"sandboxes[#{@id}][favourite]"}
          label="Favourite"
          checked={@values.favourite}
        />
        <.input
          type="text"
          id={"sandbox-#{@id}-username"}
          name={"sandboxes[#{@id}][username]"}
          value={@values.username}
          label="In-game name"
          maxlength={SandboxProfile.username_max()}
          autocomplete="off"
        />
        <.input
          type="url"
          id={"sandbox-#{@id}-url"}
          name={"sandboxes[#{@id}][url]"}
          value={@values.url}
          label="Profile link"
          placeholder="https://"
          maxlength={SandboxProfile.profile_url_max()}
          autocomplete="off"
        />
      <% else %>
        <div class="profiles-sandbox-row__saved cluster cluster--tight subtle">
          <span :if={@listed.entry.favourite}>Favourite</span>
          <span :if={@listed.entry.sandbox_username}>{@listed.entry.sandbox_username}</span>
          <span :if={@listed.entry.profile_url}>{@listed.entry.profile_url}</span>
        </div>
      <% end %>
      <.input
        type="checkbox"
        id={"sandbox-#{@id}-clear"}
        name={"sandboxes[#{@id}][clear]"}
        label="Remove"
        checked={@values.clear}
      />
    </div>
    """
  end

  defp sandbox_options(choices), do: Enum.map(choices, &{&1.name, &1.id})

  defp values(listed, submitted) do
    case Map.get(submitted, Integer.to_string(listed.sandbox.id)) do
      %{} = form -> %{form | username: string_value(form.username), url: string_value(form.url)}
      nil -> saved(listed.entry)
    end
  end

  defp saved(%SandboxProfile{} = entry) do
    %{
      favourite: entry.favourite,
      username: entry.sandbox_username || "",
      url: entry.profile_url || "",
      clear: false
    }
  end

  defp string_value(value) when is_binary(value), do: value
  defp string_value(_value), do: ""
end
