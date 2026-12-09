defmodule OpenSbcWeb.UpdateHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.CommunityComponents

  alias OpenSbc.Community.Domain.{Update, UpdateComment}
  alias OpenSbcWeb.{Markdown, MediaUrls, SandboxComponents}

  embed_templates "update_html/*"

  attr :form, Phoenix.HTML.Form, required: true
  attr :action, :string, required: true
  attr :method, :string, default: "post"
  attr :cover_file, :string, default: nil
  attr :submit_label, :string, required: true
  attr :cancel_path, :string, required: true

  def update_form(assigns) do
    ~H"""
    <.form for={@form} action={@action} method={@method} multipart class="form">
      <.input field={@form[:title]} label="Title" maxlength={Update.title_max()} required />
      <.input
        field={@form[:content]}
        type="textarea"
        label="Update"
        hint="Markdown works here: headings, lists, links and emphasis."
        rows="16"
        maxlength={Update.content_max()}
        required
      />
      <figure :if={@cover_file} class="community-cover-preview">
        <img src={MediaUrls.url(@cover_file)} alt="The current cover image" decoding="async" />
      </figure>
      <.input
        field={@form[:cover]}
        type="file"
        label={if @cover_file, do: "Replace the cover image", else: "Cover image"}
        hint="PNG, JPEG, WebP or GIF, up to 2 MB."
        accept="image/png,image/jpeg,image/webp,image/gif"
        optional
      />
      <.input
        :if={@cover_file}
        field={@form[:remove_cover]}
        type="checkbox"
        label="Remove the cover image"
      />
      <fieldset class="community-choices">
        <legend class="field__label">Visibility</legend>
        <label class="choice">
          <input
            type="radio"
            name={@form[:status].name}
            value="published"
            checked={@form[:status].value == "published"}
          />
          <span>
            <span class="field__label">Publish</span>
            <span class="field__hint">Everyone can read it, and it goes out in the updates feed.</span>
          </span>
        </label>
        <label class="choice">
          <input
            type="radio"
            name={@form[:status].name}
            value="draft"
            checked={@form[:status].value != "published"}
          />
          <span>
            <span class="field__label">Save as a draft</span>
            <span class="field__hint">Only the sandbox owner and site staff can see it.</span>
          </span>
        </label>
      </fieldset>
      <div class="form__actions">
        <.button type="submit" variant="primary">{@submit_label}</.button>
        <.link_button href={@cancel_path} variant="quiet">Cancel</.link_button>
      </div>
    </.form>
    """
  end

  def structured_data(sandbox, update) do
    if Update.published?(update) do
      json_ld(
        without_blank_values(%{
          "@context" => "https://schema.org",
          "@type" => "BlogPosting",
          "headline" => update.title,
          "datePublished" => DateTime.to_iso8601(Update.shown_at(update)),
          "dateModified" => DateTime.to_iso8601(update.updated_at),
          "author" => %{"@type" => "Person", "name" => update.author_name},
          "publisher" => %{"@type" => "Organization", "name" => sandbox.name},
          "mainEntityOfPage" =>
            OpenSbcWeb.Endpoint.url() <> ~p"/sandboxes/#{sandbox.slug}/updates/#{update.id}",
          "image" => MediaUrls.absolute_url(update.cover_original_file)
        })
      )
    else
      ""
    end
  end
end
