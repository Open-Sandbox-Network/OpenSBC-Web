defmodule OpenSbcWeb.JobController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Community.Application.{
    AuthorisePosting,
    ChangeJobStatus,
    DeleteJob,
    FetchManagedJob,
    ListJobBoard,
    ListSandboxJobs,
    PostJob,
    ReviseJob,
    ShowJob
  }

  alias OpenSbc.Input.Domain.Excerpt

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
    |> render(:index, Map.put(board, :page, page))
  end

  def show(conn, %{"id" => id}) do
    case ShowJob.call(id, conn.assigns.viewer) do
      {:ok, view} ->
        conn
        |> put_page(
          page_title: "#{view.job.title} at #{view.sandbox.name}",
          page_description: Excerpt.from_markdown(view.job.description, @description_length),
          section: :index,
          canonical_path: ~p"/jobs/#{view.job.id}"
        )
        |> render(:show, view)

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
        form = form_for(%{"compensation_type" => "volunteer"}, "job")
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
            render_form(conn, :edit, sandbox, job, form_for(job_params, "job", errors), 422)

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

  defp rerender_new(conn, slug, job_params, errors, status) do
    case AuthorisePosting.call(slug, conn.assigns.viewer) do
      {:ok, sandbox} ->
        render_form(conn, :new, sandbox, nil, form_for(job_params, "job", errors), status)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp render_form(conn, template, sandbox, job, form, status) do
    heading = if template == :new, do: "Post a role", else: "Edit role"

    conn
    |> put_status(status)
    |> put_page(page_title: "#{heading} · #{sandbox.name}", section: :index)
    |> render(template, sandbox: sandbox, job: job, form: form)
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
