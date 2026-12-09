defmodule OpenSbcWeb.UpdateController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Community.Application.{
    AuthorisePosting,
    CreateUpdate,
    DeleteUpdate,
    FetchManagedUpdate,
    ListSandboxUpdates,
    ReviseUpdate,
    ShowUpdate
  }

  alias OpenSbc.Input.Domain.Excerpt
  alias OpenSbcWeb.MediaUrls

  @description_length 200

  def index(conn, %{"slug" => slug} = params) do
    page = page_number(params)

    case ListSandboxUpdates.call(slug, conn.assigns.viewer, page) do
      {:ok, listing} ->
        path = ~p"/sandboxes/#{listing.sandbox.slug}/updates"

        conn
        |> put_page(
          page_title: "Updates from #{listing.sandbox.name}",
          page_description: "Updates from #{listing.sandbox.name}.",
          section: :index,
          canonical_path: if(page == 1, do: path)
        )
        |> render(:index, Map.put(listing, :page, page))

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def show(conn, %{"slug" => slug, "id" => id}) do
    case ShowUpdate.call(id, conn.assigns.viewer) do
      {:ok, view} ->
        if view.sandbox.slug == slug do
          render_show(conn, view, form_for(%{}, "comment"), 200)
        else
          redirect(conn, to: ~p"/sandboxes/#{view.sandbox.slug}/updates/#{view.update.id}")
        end

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def render_show(conn, view, comment_form, status) do
    conn
    |> put_status(status)
    |> assign(:captcha, conn.assigns.viewer != nil and view.update.status == "published")
    |> put_page(
      page_title: view.update.title,
      page_description: Excerpt.from_markdown(view.update.content, @description_length),
      section: :index,
      canonical_path: ~p"/sandboxes/#{view.sandbox.slug}/updates/#{view.update.id}",
      og_type: "article",
      og_image: MediaUrls.absolute_url(view.update.cover_original_file)
    )
    |> put_view(html: OpenSbcWeb.UpdateHTML)
    |> render(:show, Map.put(view, :comment_form, comment_form))
  end

  def new(conn, %{"slug" => slug}) do
    case AuthorisePosting.call(slug, conn.assigns.viewer) do
      {:ok, sandbox} ->
        render_form(conn, :new, sandbox, nil, form_for(%{"status" => "published"}, "update"), 200)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def create(conn, %{"slug" => slug} = params) do
    update_params = nested_params(params, "update")
    cover_path = upload_path(update_params["cover"])

    case CreateUpdate.call(slug, conn.assigns.viewer, update_params, cover_path) do
      {:ok, created} ->
        conn
        |> put_flash(:info, saved_message(created.status))
        |> redirect(to: ~p"/sandboxes/#{created.sandbox.slug}/updates/#{created.update_id}")

      {:error, {:invalid, errors}} ->
        rerender_new(conn, slug, update_params, errors, 422)

      {:error, :rate_limited} ->
        conn
        |> put_flash(
          :error,
          "You posted an update a few minutes ago. Wait five minutes between new updates."
        )
        |> rerender_new(slug, update_params, [], 429)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def edit(conn, %{"slug" => slug, "id" => id}) do
    case FetchManagedUpdate.call(slug, id, conn.assigns.viewer) do
      {:ok, %{sandbox: sandbox, update: update}} ->
        values = %{
          "title" => update.title,
          "content" => update.content,
          "status" => update.status
        }

        render_form(conn, :edit, sandbox, update, form_for(values, "update"), 200)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def update(conn, %{"slug" => slug, "id" => id} = params) do
    update_params = nested_params(params, "update")
    cover_path = upload_path(update_params["cover"])

    case ReviseUpdate.call(slug, id, conn.assigns.viewer, update_params, cover_path) do
      {:ok, revised} ->
        conn
        |> put_flash(:info, saved_message(revised.status))
        |> redirect(to: ~p"/sandboxes/#{revised.sandbox.slug}/updates/#{revised.update_id}")

      {:error, {:invalid, errors}} ->
        case FetchManagedUpdate.call(slug, id, conn.assigns.viewer) do
          {:ok, %{sandbox: sandbox, update: update}} ->
            form = form_for(update_params, "update", errors)
            render_form(conn, :edit, sandbox, update, form, 422)

          {:error, reason} ->
            refuse(conn, reason)
        end

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def delete(conn, %{"slug" => slug, "id" => id}) do
    case DeleteUpdate.call(slug, id, conn.assigns.viewer) do
      {:ok, sandbox} ->
        conn
        |> put_flash(:info, "Update deleted.")
        |> redirect(to: ~p"/sandboxes/#{sandbox.slug}/updates")

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp rerender_new(conn, slug, update_params, errors, status) do
    case AuthorisePosting.call(slug, conn.assigns.viewer) do
      {:ok, sandbox} ->
        render_form(conn, :new, sandbox, nil, form_for(update_params, "update", errors), status)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp render_form(conn, template, sandbox, update, form, status) do
    heading = if template == :new, do: "New update", else: "Edit update"

    conn
    |> put_status(status)
    |> put_page(page_title: "#{heading} · #{sandbox.name}", section: :index)
    |> render(template, sandbox: sandbox, update: update, form: form)
  end

  defp saved_message("published"), do: "Update published."
  defp saved_message(_draft), do: "Draft saved."

  defp refuse(conn, :forbidden), do: forbidden(conn)
  defp refuse(conn, _not_found), do: not_found(conn)

  defp nested_params(params, key) do
    case params[key] do
      nested when is_map(nested) and not is_struct(nested) -> nested
      _missing -> %{}
    end
  end

  defp upload_path(%Plug.Upload{path: path}), do: path
  defp upload_path(_value), do: nil
end
