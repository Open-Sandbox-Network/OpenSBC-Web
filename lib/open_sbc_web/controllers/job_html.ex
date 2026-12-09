defmodule OpenSbcWeb.JobHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.CommunityComponents

  alias OpenSbc.Community.Domain.{Job, WebAddress}
  alias OpenSbc.Input.Domain.Excerpt
  alias OpenSbcWeb.{Markdown, MediaUrls, SandboxComponents}

  embed_templates "job_html/*"

  @structured_description_length 5000

  attr :form, Phoenix.HTML.Form, required: true
  attr :action, :string, required: true
  attr :method, :string, default: "post"
  attr :submit_label, :string, required: true
  attr :cancel_path, :string, required: true

  def job_form(assigns) do
    ~H"""
    <.form for={@form} action={@action} method={@method} class="form">
      <fieldset class="fieldset">
        <legend>The role</legend>
        <.input
          field={@form[:title]}
          label="Job title"
          maxlength={Job.max_length(:title)}
          required
        />
        <.input
          field={@form[:position_type]}
          type="select"
          label="Role type"
          options={Job.position_options()}
          prompt="Choose a role type"
          required
        />
        <.input
          field={@form[:custom_position]}
          label="Role name"
          hint="Used when the role type is Other."
          maxlength={Job.max_length(:custom_position)}
          optional
        />
        <.input
          field={@form[:description]}
          type="textarea"
          label="Description"
          hint="What the role involves. Markdown works here."
          rows="8"
          maxlength={Job.max_length(:description)}
          required
        />
        <.input
          field={@form[:requirements]}
          type="textarea"
          label="Requirements"
          hint="The skills, experience or time you are looking for."
          rows="6"
          maxlength={Job.max_length(:requirements)}
          required
        />
        <.input
          field={@form[:additional_info]}
          type="textarea"
          label="More information"
          rows="4"
          maxlength={Job.max_length(:additional_info)}
          optional
        />
      </fieldset>

      <fieldset class="fieldset">
        <legend>Applying and pay</legend>
        <.input
          field={@form[:application_method]}
          type="textarea"
          label="How to apply"
          hint="Where to send a message or an application. Markdown works here."
          rows="4"
          maxlength={Job.max_length(:application_method)}
          required
        />
        <.input
          field={@form[:compensation_type]}
          type="select"
          label="Pay"
          options={Job.compensation_options()}
        />
        <.input
          field={@form[:compensation_details]}
          label="Pay details"
          maxlength={Job.max_length(:compensation_details)}
          optional
        />
        <.input
          field={@form[:deadline]}
          type="date"
          label="Closing date"
          hint="The role leaves the jobs board after this date."
          optional
        />
      </fieldset>

      <div class="form__actions">
        <.button type="submit" variant="primary">{@submit_label}</.button>
        <.link_button href={@cancel_path} variant="quiet">Cancel</.link_button>
      </div>
    </.form>
    """
  end

  def structured_data(job, sandbox, true) do
    json_ld(
      without_blank_values(%{
        "@context" => "https://schema.org",
        "@type" => "JobPosting",
        "title" => job.title,
        "description" => Excerpt.from_markdown(job.description, @structured_description_length),
        "datePosted" => job.inserted_at |> DateTime.to_date() |> Date.to_iso8601(),
        "validThrough" => job.deadline && Date.to_iso8601(job.deadline),
        "employmentType" => Job.employment_type(job),
        "hiringOrganization" =>
          without_blank_values(%{
            "@type" => "Organization",
            "name" => sandbox.name,
            "sameAs" => sandbox.website_url,
            "logo" => MediaUrls.absolute_url(sandbox.icon_file)
          }),
        "jobLocationType" => "TELECOMMUTE",
        "applicantLocationRequirements" => %{
          "@type" => "AdministrativeArea",
          "name" => "Worldwide"
        },
        "directApply" => false,
        "url" => OpenSbcWeb.Endpoint.url() <> ~p"/jobs/#{job.id}"
      })
    )
  end

  def structured_data(_job, _sandbox, _accepting), do: ""

  def show_all_path(sandbox, true), do: ~p"/sandboxes/#{sandbox.slug}/jobs?#{%{show: "all"}}"
  def show_all_path(sandbox, false), do: ~p"/sandboxes/#{sandbox.slug}/jobs"

  def board_path(nil), do: ~p"/jobs"
  def board_path(position), do: ~p"/jobs?#{%{position: position}}"

  def board_params(nil), do: %{}
  def board_params(position), do: %{"position" => position}

  def contact_href(%{discord_invite: invite}) when is_binary(invite) and invite != "",
    do: "https://discord.gg/" <> invite

  def contact_href(%{community_url: url}) do
    if WebAddress.safe?(url), do: url
  end

  def contact_label(%{discord_invite: invite}) when is_binary(invite) and invite != "",
    do: "Join the Discord"

  def contact_label(_sandbox), do: "Visit the community"
end
