defmodule OpenSbcWeb.ManageComponents do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Directory.Domain.Listings.{ClaimRules, ListingAccess, ListingFields, OwnedListing}
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Verification.Domain.Verification
  alias OpenSbcWeb.MediaUrls

  @image_types "image/png,image/jpeg,image/webp,image/gif"

  @activity_labels %{
    "create_update" => "Created an update",
    "publish_update" => "Published an update",
    "edit_update" => "Edited an update",
    "delete_update" => "Deleted an update",
    "delete_comment" => "Deleted a comment",
    "respond_review" => "Replied to a review",
    "delete_review_response" => "Removed a review reply",
    "create_job" => "Posted a job",
    "edit_job" => "Edited a job",
    "reopen_job" => "Reopened a job",
    "pause_job" => "Paused a job",
    "close_job" => "Closed a job",
    "delete_job" => "Deleted a job",
    "assign_technology" => "Added a technology",
    "remove_technology" => "Removed a technology",
    "import_technologies" => "Imported technologies",
    "label_category" => "Labelled a category",
    "add_source_link" => "Added a source link",
    "remove_source_link" => "Removed a source link",
    "verification_check" => "Checked the domain"
  }

  def image_types, do: @image_types

  attr :quota, :map, required: true

  def quota(assigns) do
    ~H"""
    <div class="stat-row manage-quota">
      <div class="stat">
        <span class="stat__value">{@quota.used}</span>
        <span class="stat__label">Owned</span>
      </div>
      <div class="stat">
        <span class="stat__value">{@quota.remaining}</span>
        <span class="stat__label">Still available</span>
      </div>
    </div>
    """
  end

  attr :listing, OwnedListing, required: true

  def listing_state(assigns) do
    ~H"""
    <span class="cluster cluster--tight">
      <.badge :if={!@listing.published} tone="danger">Hidden</.badge>
      <.badge :if={@listing.locked} tone="warning">Locked</.badge>
      <.badge :if={@listing.publishing_suspended} tone="warning">Publishing paused</.badge>
      <span
        :if={@listing.published and !@listing.locked and !@listing.publishing_suspended}
        class="subtle"
      >
        Public
      </span>
    </span>
    """
  end

  attr :status, :atom, required: true

  def claim_status(%{status: :approved} = assigns) do
    ~H"""
    <.badge tone="positive">Approved</.badge>
    """
  end

  def claim_status(%{status: :rejected} = assigns) do
    ~H"""
    <.badge tone="danger">Declined</.badge>
    """
  end

  def claim_status(assigns) do
    ~H"""
    <.badge tone="accent">Waiting for review</.badge>
    """
  end

  attr :verification, Verification, default: nil
  attr :badge, :boolean, default: false

  def verification_badge(assigns) do
    assigns = assign(assigns, :label, verification_label(assigns.verification, assigns.badge))

    ~H"""
    <.badge tone={elem(@label, 1)}>
      <.icon :if={@badge} name="shield" class="icon--small" />
      {elem(@label, 0)}
    </.badge>
    """
  end

  defp verification_label(_verification, true), do: {"Domain verified", "positive"}
  defp verification_label(nil, _badge), do: {"Not verified", nil}

  defp verification_label(%Verification{status: :verified}, _badge),
    do: {"Check again", "warning"}

  defp verification_label(%Verification{status: :lapsed}, _badge), do: {"Lapsed", "warning"}
  defp verification_label(%Verification{status: :revoked}, _badge), do: {"Revoked", "danger"}
  defp verification_label(%Verification{}, _badge), do: {"Not verified", nil}

  attr :sandbox, SandboxSummary, required: true

  def owner_notices(assigns) do
    assigns =
      assign(assigns,
        hidden: !assigns.sandbox.published,
        locked: ListingAccess.locked_for_owner?(assigns.sandbox),
        paused: publishing_paused?(assigns.sandbox),
        staff_view: assigns.sandbox.viewer_is_staff and !assigns.sandbox.viewer_owns
      )

    ~H"""
    <div :if={@hidden or @locked or @paused or @staff_view} class="stack">
      <.notice :if={@hidden} tone="warning" icon="alert">
        <p>This sandbox is hidden from the Index. Only you and staff can see it.</p>
      </.notice>
      <.notice :if={@locked} tone="warning" icon="alert">
        <p>An administrator locked this sandbox. You cannot edit its listing now.</p>
      </.notice>
      <.notice :if={@paused} tone="warning" icon="alert">
        <p>An administrator paused publishing, so you cannot post updates or jobs now.</p>
      </.notice>
      <.notice :if={@staff_view} icon="shield">
        <p>
          You are managing this sandbox as staff. Notices, publishing and locks are in the <a href={
            ~p"/admin/sandboxes/#{@sandbox.id}/edit"
          }>admin editor</a>.
        </p>
      </.notice>
    </div>
    """
  end

  defp publishing_paused?(%SandboxSummary{
         viewer_owns: true,
         owner: %{publishing_suspended: true}
       }),
       do: true

  defp publishing_paused?(%SandboxSummary{}), do: false

  attr :form, Phoenix.HTML.Form, required: true
  attr :action, :string, required: true
  attr :method, :string, default: "post"
  attr :submit_label, :string, required: true
  attr :sandbox, SandboxSummary, default: nil

  def listing_form(assigns) do
    assigns =
      assign(assigns,
        icon_file: assigns.sandbox && assigns.sandbox.icon_file,
        banner_file: assigns.sandbox && assigns.sandbox.banner_file
      )

    ~H"""
    <.form for={@form} action={@action} method={@method} multipart class="form">
      <fieldset class="fieldset">
        <legend>About</legend>
        <.input field={@form[:name]} label="Name" maxlength="100" required autocomplete="off" />
        <.input
          field={@form[:description]}
          type="textarea"
          label="Description"
          rows="6"
          maxlength="2000"
          optional
        />
        <.input
          field={@form[:tags]}
          label="Tags"
          hint="Up to 8, separated by commas."
          maxlength="300"
          optional
        />
        <div class="manage-form-pair">
          <.input
            field={@form[:dimension]}
            type="select"
            label="Dimension"
            options={ListingFields.dimensions()}
          />
          <.input
            field={@form[:access_stage]}
            type="select"
            label="Access"
            options={ListingFields.access_stages()}
          />
        </div>
      </fieldset>

      <fieldset class="fieldset">
        <legend>Links</legend>
        <.input
          field={@form[:website_url]}
          type="url"
          label="Website"
          placeholder="https://"
          maxlength="2048"
          optional
        />
        <.input
          field={@form[:discord_invite]}
          label="Discord invite"
          hint="The invite link or code, for example discord.gg/yourcode."
          maxlength="200"
          optional
        />
        <.input
          field={@form[:community_url]}
          type="url"
          label="Other community link"
          hint="For communities that are not on Discord."
          placeholder="https://"
          maxlength="2048"
          optional
        />
      </fieldset>

      <fieldset class="fieldset">
        <legend>Status</legend>
        <.input
          field={@form[:website_status]}
          label="Website status"
          list="manage-website-statuses"
          maxlength="100"
          optional
        />
        <datalist id="manage-website-statuses">
          <option :for={status <- ListingFields.website_status_suggestions()} value={status}></option>
        </datalist>
        <.input
          field={@form[:client_status]}
          label="Client status"
          hint="Where people can play, for example Windows, macOS, Linux."
          list="manage-client-statuses"
          maxlength="100"
          optional
        />
        <datalist id="manage-client-statuses">
          <option :for={status <- ListingFields.client_status_suggestions()} value={status}></option>
        </datalist>
      </fieldset>

      <fieldset class="fieldset">
        <legend>Images</legend>
        <div class="manage-image-field">
          <.platform_icon
            :if={@icon_file}
            name={@form[:name].value || ""}
            src={MediaUrls.url(@icon_file)}
            size="large"
          />
          <.input
            field={@form[:icon]}
            type="file"
            label={if @icon_file, do: "Replace icon", else: "Icon"}
            hint="PNG, JPEG, WebP or GIF, up to 2 MB. Square images work best."
            accept={image_types()}
            optional
          />
        </div>
        <div class="manage-image-field manage-image-field--wide">
          <img
            :if={@banner_file}
            class="manage-banner-preview"
            src={MediaUrls.url(@banner_file)}
            alt=""
            loading="lazy"
            decoding="async"
          />
          <.input
            field={@form[:banner]}
            type="file"
            label={if @banner_file, do: "Replace banner", else: "Banner"}
            hint="PNG, JPEG, WebP or GIF, up to 4 MB. Wide images work best."
            accept={image_types()}
            optional
          />
        </div>
      </fieldset>

      <div class="form__actions">
        <.button type="submit" variant="primary">{@submit_label}</.button>
        <.link_button href={~p"/manage"} variant="quiet">Cancel</.link_button>
      </div>
    </.form>
    """
  end

  attr :target, :any, required: true
  attr :form, Phoenix.HTML.Form, required: true
  attr :notice, :string, default: nil

  def claim_panel(%{target: :not_found} = assigns) do
    ~H"""
    <.notice tone="warning" icon="alert">
      <p>We could not find that sandbox. It may have been removed or hidden.</p>
    </.notice>
    """
  end

  def claim_panel(%{target: %{block: nil}} = assigns) do
    ~H"""
    <section class="card stack" aria-labelledby="claim-heading">
      <h2 id="claim-heading" class="card__title">Claim {@target.sandbox.name}</h2>
      <p class="muted">
        Tell us how you are connected to this sandbox and where we can confirm it, for
        example your role and a link to your staff page. An administrator reviews every claim.
      </p>
      <.notice :if={@notice} tone="danger" icon="alert">
        <p>{@notice}</p>
      </.notice>
      <.form for={@form} action={~p"/sandboxes/#{@target.sandbox.slug}/claims"} class="form">
        <.input
          field={@form[:message]}
          type="textarea"
          label="Message"
          hint="10 to 500 characters."
          rows="5"
          minlength="10"
          maxlength="500"
          required
        />
        <div class="form__actions">
          <.button type="submit" variant="primary">Send claim</.button>
          <.link_button href={~p"/manage"} variant="quiet">Cancel</.link_button>
        </div>
      </.form>
    </section>
    """
  end

  def claim_panel(assigns) do
    ~H"""
    <.notice tone="warning" icon="alert">
      <p>
        {ClaimRules.block_message(@target.block)}
        <a href={~p"/sandboxes/#{@target.sandbox.slug}"}>Open {@target.sandbox.name}</a>
      </p>
    </.notice>
    """
  end

  @spec activity_label(String.t()) :: String.t()
  def activity_label(action) do
    Map.get_lazy(@activity_labels, action, fn ->
      action |> String.replace("_", " ") |> String.capitalize()
    end)
  end

  @spec activity_detail(map()) :: String.t() | nil
  def activity_detail(%{action: "verification_check", details: "passed"}), do: "Passed"
  def activity_detail(%{action: "verification_check", details: "failed"}), do: "Failed"
  def activity_detail(%{details: "reviewer:" <> _reviewer}), do: nil
  def activity_detail(%{details: details}), do: details
end
