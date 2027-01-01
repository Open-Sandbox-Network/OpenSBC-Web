defmodule OpenSbcWeb.JobController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Community.Application.{
    AuthorisePosting,
    ChangeJobStatus,
    ConfirmJobApplication,
    DeleteJob,
    FetchManagedJob,
    ListJobApplications,
    ListJobBoard,
    ListSandboxJobs,
    PostJob,
    ReviseJob,
    ShowJob,
    ShowJobApplicationNotice,
    SubmitJobApplication,
    UpdateJobApplication
  }

  alias OpenSbc.Input.Domain.Excerpt
  alias OpenSbc.Community.Domain.Job
  alias OpenSbc.FeatureFlags.Application.FeatureFlags
  alias OpenSbc.Advertising.Application.Promotions
  alias OpenSbc.Advertising.Application.HousePromotions
  alias OpenSbcWeb.ClientAddress

  @description_length 200

  def index(conn, params) do
    page = page_number(params)
    {:ok, board} = ListJobBoard.call(params["position"], page)

    conn
    |> put_page(
      page_title: "Jobs",
      page_description: "Volunteer and paid roles at sandbox communities on the OpenSBC Index.",
      section: :index,
      canonical_path: if(page == 1 and is_nil(board.position), do: ~p"/jobs")
    )
    |> render(
      :index,
      board
      |> Map.put(:page, page)
      |> Map.put(:sponsored_ads, Promotions.featured("job"))
      |> Map.put(:house_ads, HousePromotions.featured("jobs"))
    )
  end

  def show(conn, %{"id" => id}) do
    case ShowJob.call(id, conn.assigns.viewer) do
      {:ok, view} ->
        view =
          Map.put(
            view,
            :ats_retirement_on,
            ShowJobApplicationNotice.rollout_dates().retirement_on
          )

        conn
        |> put_page(
          page_title: "#{view.job.title} at #{view.sandbox.name}",
          page_description: Excerpt.from_markdown(view.job.description, @description_length),
          section: :index,
          canonical_path: ~p"/jobs/#{view.job.id}"
        )
        |> render(:show, Map.put(view, :application_form, form_for(%{}, "application")))

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def sandbox_index(conn, %{"slug" => slug} = params) do
    page = page_number(params)
    show_all? = params["show"] == "all"

    case ListSandboxJobs.call(slug, conn.assigns.viewer, show_all?, page) do
      {:ok, listing} ->
        path = ~p"/sandboxes/#{listing.sandbox.slug}/jobs"

        conn
        |> put_page(
          page_title: "Jobs at #{listing.sandbox.name}",
          page_description: "Open roles at #{listing.sandbox.name}.",
          section: :index,
          canonical_path: if(page == 1 and not show_all?, do: path)
        )
        |> render(:sandbox_index, Map.put(listing, :page, page))

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def new(conn, %{"slug" => slug}) do
    case AuthorisePosting.call(slug, conn.assigns.viewer) do
      {:ok, sandbox} ->
        ats_state = FeatureFlags.state("ats_applications")

        form =
          form_for(
            %{
              "compensation_type" => "volunteer",
              "ats_enabled" => to_string(ats_state == :required)
            },
            "job"
          )

        render_form(conn, :new, sandbox, nil, form, 200)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def create(conn, %{"slug" => slug} = params) do
    job_params = nested_params(params, "job")

    case PostJob.call(slug, conn.assigns.viewer, job_params) do
      {:ok, posted} ->
        conn
        |> put_flash(:info, "Role posted.")
        |> redirect(to: ~p"/jobs/#{posted.job_id}")

      {:error, {:invalid, errors}} ->
        rerender_new(conn, slug, job_params, errors, 422)

      {:error, :rate_limited} ->
        conn
        |> put_flash(
          :error,
          "You posted a role a few minutes ago. Wait ten minutes between new roles."
        )
        |> rerender_new(slug, job_params, [], 429)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def edit(conn, %{"id" => id}) do
    case FetchManagedJob.call(id, conn.assigns.viewer) do
      {:ok, %{job: job, sandbox: sandbox}} ->
        render_form(conn, :edit, sandbox, job, form_for(form_values(job), "job"), 200)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def update(conn, %{"id" => id} = params) do
    job_params = nested_params(params, "job")

    case ReviseJob.call(id, conn.assigns.viewer, job_params) do
      {:ok, revised} ->
        conn
        |> put_flash(:info, "Role saved.")
        |> redirect(to: ~p"/jobs/#{revised.job_id}")

      {:error, {:invalid, errors}} ->
        case FetchManagedJob.call(id, conn.assigns.viewer) do
          {:ok, %{job: job, sandbox: sandbox}} ->
            render_form(
              conn,
              :edit,
              sandbox,
              job,
              form_for(redisplayable(job_params), "job", errors),
              422
            )

          {:error, reason} ->
            refuse(conn, reason)
        end

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def update_status(conn, %{"id" => id} = params) do
    case ChangeJobStatus.call(id, conn.assigns.viewer, params["status"]) do
      {:ok, changed} ->
        conn
        |> put_flash(:info, status_message(changed.status))
        |> redirect(to: ~p"/jobs/#{changed.job_id}")

      {:error, {:invalid, _errors}} ->
        conn
        |> put_flash(:error, "Choose open, paused or closed.")
        |> redirect(to: ~p"/jobs/#{id}")

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def delete(conn, %{"id" => id}) do
    case DeleteJob.call(id, conn.assigns.viewer) do
      {:ok, sandbox} ->
        conn
        |> put_flash(:info, "Role deleted.")
        |> redirect(to: ~p"/sandboxes/#{sandbox.slug}/jobs")

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def applications(conn, %{"id" => id}) do
    case ListJobApplications.call(id, conn.assigns.viewer) do
      {:ok, listing} ->
        conn
        |> put_page(
          page_title: "Applicants · #{listing.job.title}",
          page_description: "Review and manage applications for #{listing.job.title}.",
          section: :index
        )
        |> put_resp_header("cache-control", "no-store")
        |> render(:applications, listing)

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def submit_application(conn, %{"id" => id} = params) do
    application_params = nested_params(params, "application")
    link_for = fn token -> url(~p"/job-applications/confirm/#{token}") end

    case SubmitJobApplication.call(id, application_params, ClientAddress.ip(conn), link_for) do
      {:ok, :verification_sent} ->
        conn
        |> put_flash(
          :info,
          "If your application can be accepted, we'll email a link to confirm your address."
        )
        |> redirect(to: ~p"/jobs/#{id}" <> "#application-received")

      {:error, {:invalid, errors}} ->
        rerender_job(conn, id, application_params, errors, 422)

      {:error, :closed} ->
        conn
        |> put_flash(:error, "This role is no longer accepting applications.")
        |> redirect(to: ~p"/jobs/#{id}")

      {:error, :not_enabled} ->
        conn
        |> put_flash(:error, "This role uses its existing application process.")
        |> redirect(to: ~p"/jobs/#{id}")

      {:error, :rate_limited} ->
        conn
        |> put_flash(:error, "You have sent several applications recently. Try again later.")
        |> redirect(to: ~p"/jobs/#{id}" <> "#apply")

      {:error, :not_found} ->
        not_found(conn)

      {:error, :storage} ->
        conn
        |> put_flash(:error, "We could not save your application. Please try again.")
        |> redirect(to: ~p"/jobs/#{id}" <> "#apply")

      {:error, :delivery_failed} ->
        conn
        |> put_flash(:error, "We could not send the confirmation email. Please try again.")
        |> redirect(to: ~p"/jobs/#{id}" <> "#apply")

      {:error, :invalid_request} ->
        conn
        |> put_flash(:error, "We could not process that application. Please try again.")
        |> redirect(to: ~p"/jobs/#{id}" <> "#apply")
    end
  end

  def confirm_application(conn, %{"token" => token}) do
    case ConfirmJobApplication.call(token) do
      {:ok, job_id} ->
        conn
        |> put_flash(
          :info,
          "Your email is confirmed. Your application was sent if still eligible."
        )
        |> redirect(to: ~p"/jobs/#{job_id}")

      {:error, :invalid} ->
        conn
        |> put_flash(:error, "That application confirmation link expired or was already used.")
        |> redirect(to: ~p"/jobs")

      {:error, _reason} ->
        conn
        |> put_flash(:error, "We could not confirm your application. Please try again.")
        |> redirect(to: ~p"/jobs")
    end
  end

  def update_application(conn, %{"id" => id, "application_id" => application_id} = params) do
    application_params = nested_params(params, "application")

    case UpdateJobApplication.call(id, application_id, conn.assigns.viewer, application_params) do
      :ok ->
        conn
        |> put_flash(:info, "Candidate review saved.")
        |> redirect(to: ~p"/jobs/#{id}/applications")

      {:error, {:invalid, errors}} ->
        conn
        |> put_flash(:error, Enum.map_join(errors, " ", fn {_field, error} -> error end))
        |> redirect(to: ~p"/jobs/#{id}/applications")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp rerender_job(conn, id, params, errors, status) do
    case ShowJob.call(id, conn.assigns.viewer) do
      {:ok, view} ->
        view =
          Map.put(
            view,
            :ats_retirement_on,
            ShowJobApplicationNotice.rollout_dates().retirement_on
          )

        conn
        |> put_status(status)
        |> put_page(
          page_title: "#{view.job.title} at #{view.sandbox.name}",
          page_description: Excerpt.from_markdown(view.job.description, @description_length),
          section: :index
        )
        |> render(
          :show,
          Map.put(view, :application_form, form_for(redisplayable(params), "application", errors))
        )

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp rerender_new(conn, slug, job_params, errors, status) do
    case AuthorisePosting.call(slug, conn.assigns.viewer) do
      {:ok, sandbox} ->
        render_form(
          conn,
          :new,
          sandbox,
          nil,
          form_for(redisplayable(job_params), "job", errors),
          status
        )

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp render_form(conn, template, sandbox, job, form, status) do
    heading = if template == :new, do: "Post a role", else: "Edit role"
    ats_state = FeatureFlags.state("ats_applications")

    conn
    |> put_status(status)
    |> put_page(page_title: "#{heading} · #{sandbox.name}", section: :index)
    |> render(template,
      sandbox: sandbox,
      job: job,
      form: form,
      ats_notice_visible: ShowJobApplicationNotice.visible?(),
      ats_available: ats_state in [:trial, :on, :required],
      legacy_application_retired: ats_state == :required,
      ats_schedule: ShowJobApplicationNotice.rollout_dates()
    )
  end

  defp form_values(job) do
    %{
      "title" => job.title,
      "position_type" => job.position_type,
      "custom_position" => job.custom_position,
      "description" => job.description,
      "requirements" => job.requirements,
      "additional_info" => job.additional_info,
      "application_method" => job.application_method,
      "compensation_type" => job.compensation_type,
      "compensation_details" => job.compensation_details,
      "ats_enabled" =>
        to_string(Job.ats_enabled_for?(job, FeatureFlags.state("ats_applications"))),
      "deadline" => job.deadline && Date.to_iso8601(job.deadline)
    }
  end

  defp status_message("open"), do: "The role is open again."
  defp status_message("paused"), do: "The role is paused."
  defp status_message(_closed), do: "The role is closed."

  defp refuse(conn, :forbidden), do: forbidden(conn)
  defp refuse(conn, _not_found), do: not_found(conn)

  defp nested_params(params, key) do
    case params[key] do
      nested when is_map(nested) and not is_struct(nested) -> nested
      _missing -> %{}
    end
  end
end
