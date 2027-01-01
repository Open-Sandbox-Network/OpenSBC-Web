defmodule OpenSbcWeb.JobHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.CommunityComponents

  alias OpenSbc.Community.Domain.{Job, JobApplication, WebAddress}
  alias OpenSbc.Input.Domain.Excerpt
  alias OpenSbcWeb.{Markdown, MediaUrls, SandboxComponents}

  embed_templates("job_html/*")

  @structured_description_length 5000

  attr(:form, Phoenix.HTML.Form, required: true)
  attr(:action, :string, required: true)
  attr(:method, :string, default: "post")
  attr(:submit_label, :string, required: true)
  attr(:cancel_path, :string, required: true)
  attr(:ats_notice_visible, :boolean, required: true)
  attr(:ats_available, :boolean, required: true)
  attr(:legacy_application_retired, :boolean, required: true)
  attr(:ats_schedule, :map, required: true)

  def job_form(assigns) do
    ~H"""
    <aside :if={@ats_notice_visible} class="stack">
      <.notice icon="info">
        <p>
          <strong>New: built-in applications</strong>
          <span :if={@ats_schedule.launch_on}>
            launch on {@ats_schedule.launch_on}. You can opt in then.
          </span>
          <span :if={!@ats_available and !@ats_schedule.launch_on}>
            are not currently available.
          </span>
          <span :if={@ats_available and not @legacy_application_retired}>
            are live. Opt in below.
          </span>
          <span :if={@legacy_application_retired}>are now required for all roles.</span>
          <span :if={!@legacy_application_retired and @ats_schedule.retirement_on}>
            Existing instructions stay available until {@ats_schedule.retirement_on}.
          </span>
        </p>
      </.notice>
    </aside>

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
          :if={@ats_available and not @legacy_application_retired}
          field={@form[:ats_enabled]}
          type="checkbox"
          label="Use the built-in application system"
          hint="Adds a candidate form and private Applicants pipeline for sandbox managers."
        />
        <.input
          :if={@legacy_application_retired}
          field={@form[:ats_enabled]}
          type="checkbox"
          label="Use the built-in application system"
          hint="ATS is required for every role; manual instructions are retired."
          checked
          disabled
        />
        <p :if={@ats_available and not @legacy_application_retired} class="muted">
          When enabled, candidates can submit a resume link and cover note. After saving, use
          “Review applicants” on the role page to manage stages and private notes.
        </p>
        <p :if={!@ats_available} class="muted">
          <span :if={@ats_schedule.launch_on}>The ATS launches on {@ats_schedule.launch_on}.</span>
          Candidates use the current application instructions.
        </p>
        <.input
          :if={!@legacy_application_retired}
          field={@form[:application_method]}
          type="textarea"
          label="Application instructions"
          hint="Used for the existing process, or as extra context with the ATS."
          rows="4"
          maxlength={Job.max_length(:application_method)}
          optional
        />
        <p :if={@legacy_application_retired} class="muted">
          The old manual application instructions have been retired. Candidates apply through the
          built-in form.
        </p>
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

  attr(:job_id, :integer, required: true)
  attr(:application, :map, required: true)

  def job_application_review(assigns) do
    form =
      Phoenix.Component.to_form(
        %{
          "status" => assigns.application.status,
          "internal_notes" => assigns.application.internal_notes
        },
        as: :application,
        id: "application-#{assigns.application.id}"
      )

    assigns = assign(assigns, :form, form)

    ~H"""
    <.form
      for={@form}
      action={~p"/jobs/#{@job_id}/applications/#{@application.id}"}
      method="put"
      class="form community-job-review"
    >
      <.input
        field={@form[:status]}
        type="select"
        label="Stage"
        options={JobApplication.stage_options()}
      />
      <.input
        field={@form[:internal_notes]}
        type="textarea"
        label="Internal notes"
        rows="3"
        hint="Private to the hiring team."
        optional
      />
      <.button type="submit" size="small">Save review</.button>
    </.form>
    """
  end

  def structured_data(job, sandbox, true, direct_apply?) do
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
        "directApply" => direct_apply?,
        "url" => OpenSbcWeb.Endpoint.url() <> ~p"/jobs/#{job.id}"
      })
    )
  end

  def structured_data(_job, _sandbox, _accepting, _direct_apply?), do: ""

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
