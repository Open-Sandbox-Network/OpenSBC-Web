defmodule OpenSbcWeb.Admin.SandboxHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  alias OpenSbc.Directory.Domain.Admin.{ListingFields, SandboxFilters}

  embed_templates "sandbox_html/*"

  attr :form, Phoenix.HTML.Form, required: true

  def listing_fields(assigns) do
    ~H"""
    <fieldset class="fieldset">
      <legend>Details</legend>
      <.input field={@form[:name]} label="Name" maxlength="100" required />
      <.input
        field={@form[:website_url]}
        type="url"
        label="Website"
        placeholder="https://"
        maxlength="2048"
        optional
      />
      <div class="admin-form-row">
        <.input
          field={@form[:website_status]}
          label="Website status"
          list="admin-website-statuses"
          maxlength="100"
          hint="Online, In development, Offline or your own words."
        />
        <.input
          field={@form[:client_status]}
          label="Client"
          list="admin-client-statuses"
          maxlength="100"
          hint="Where people can play."
        />
      </div>
      <datalist id="admin-website-statuses">
        <option :for={status <- ListingFields.website_status_suggestions()} value={status}></option>
      </datalist>
      <datalist id="admin-client-statuses">
        <option :for={status <- ListingFields.client_status_suggestions()} value={status}></option>
      </datalist>
      <div class="admin-form-row">
        <.input
          field={@form[:dimension]}
          type="select"
          label="Dimension"
          options={Enum.map(ListingFields.dimensions(), &{&1, &1})}
        />
        <.input
          field={@form[:access_stage]}
          type="select"
          label="Access stage"
          options={Enum.map(ListingFields.access_stages(), &{&1, &1})}
        />
      </div>
      <div class="admin-form-row">
        <.input
          field={@form[:discord_invite]}
          label="Discord invite"
          maxlength="200"
          hint="The invite code or the full invite link."
          optional
        />
        <.input
          field={@form[:community_url]}
          type="url"
          label="Other community link"
          placeholder="https://"
          maxlength="2048"
          hint="Used when there is no Discord invite."
          optional
        />
      </div>
      <.input
        field={@form[:tags]}
        label="Tags"
        maxlength="300"
        hint="Up to 8 tags, separated by commas."
        optional
      />
      <.input
        field={@form[:description]}
        type="textarea"
        label="Description"
        maxlength="2000"
        rows="6"
        optional
      />
    </fieldset>

    <fieldset class="fieldset">
      <legend>Moderation</legend>
      <.input
        field={@form[:notice]}
        type="select"
        label="Notice"
        options={ListingFields.notice_options()}
        hint="Featured adds a badge. Caution and critical show the community notice on the sandbox page."
      />
      <.input
        field={@form[:community_notice]}
        type="textarea"
        label="Community notice"
        maxlength="5000"
        rows="4"
        hint="Context from the community, shown with a caution or critical notice."
        optional
      />
      <.input
        field={@form[:published]}
        type="checkbox"
        label="Published"
        hint="A hidden sandbox is visible only to its owner and staff."
      />
      <.input
        field={@form[:locked]}
        type="checkbox"
        label="Locked"
        hint="The owner cannot edit a locked sandbox. Staff still can."
      />
    </fieldset>
    """
  end

  def active_owner(%{owner: %{active: true} = owner}), do: owner
  def active_owner(_editor), do: nil

  def removal_summary(counts) do
    parts =
      [
        {counts.reviews, "review", "reviews"},
        {counts.comments, "comment", "comments"},
        {counts.updates, "update", "updates"},
        {counts.jobs, "job", "jobs"},
        {counts.suggestions, "suggestion", "suggestions"},
        {counts.screenshots, "screenshot", "screenshots"},
        {counts.technologies, "technology entry", "technology entries"}
      ]
      |> Enum.reject(fn {count, _singular, _plural} -> count == 0 end)
      |> Enum.map(fn {count, singular, plural} -> count_noun(count, singular, plural) end)

    join_list(parts)
  end

  defp join_list([]), do: nil
  defp join_list([only]), do: only

  defp join_list(parts) do
    {rest, [last]} = Enum.split(parts, -1)
    Enum.join(rest, ", ") <> " and " <> last
  end
end
