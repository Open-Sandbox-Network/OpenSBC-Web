defmodule OpenSbcWeb.Admin.SandboxController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.Directory.Application.Admin.{
    AssignSandboxOwner,
    CreateSandbox,
    DeleteSandbox,
    DeleteSandboxScreenshot,
    FetchSandboxEditor,
    ListAdminSandboxes,
    RemoveSandboxOwner,
    ToggleOwnerSuspension,
    UpdateSandbox
  }

  alias OpenSbc.Directory.Domain.Admin.{ListingFields, SandboxFilters}

  def index(conn, params) do
    case ListAdminSandboxes.call(conn.assigns.viewer, params, page_number(params)) do
      {:ok, result} ->
        conn
        |> put_page(page_title: "Sandboxes")
        |> render(:index, result: result, filter_params: SandboxFilters.to_params(result.filters))

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def new(conn, _params), do: render_new(conn, ListingFields.new_params(), [])

  def create(conn, params) do
    form = form_params(params, "sandbox")

    case CreateSandbox.call(conn.assigns.viewer, form) do
      {:ok, id} ->
        conn
        |> put_flash(:info, "Sandbox added. Assign an owner or keep editing below.")
        |> redirect(to: ~p"/admin/sandboxes/#{id}/edit")

      {:error, {:invalid, errors}} ->
        conn
        |> put_status(422)
        |> render_new(Map.merge(ListingFields.new_params(), form), errors)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def edit(conn, %{"id" => id}) do
    case FetchSandboxEditor.call(conn.assigns.viewer, id) do
      {:ok, editor} -> render_edit(conn, editor, ListingFields.to_params(editor.sandbox), [])
      {:error, reason} -> refuse(conn, reason)
    end
  end

  def update(conn, %{"id" => id} = params) do
    form = form_params(params, "sandbox")
    uploads = %{icon: upload_path(form["icon"]), banner: upload_path(form["banner"])}

    case UpdateSandbox.call(conn.assigns.viewer, id, form, uploads) do
      {:ok, :saved} ->
        conn
        |> put_flash(:info, "Changes saved.")
        |> redirect(to: ~p"/admin/sandboxes/#{id}/edit")

      {:ok, :unchanged} ->
        conn
        |> put_flash(:info, "Nothing changed.")
        |> redirect(to: ~p"/admin/sandboxes/#{id}/edit")

      {:error, {:invalid, errors}} ->
        rerender_edit(conn, id, form, errors)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def delete(conn, %{"id" => id} = params) do
    case DeleteSandbox.call(conn.assigns.viewer, id, params["confirm"] == "true") do
      {:ok, name} ->
        conn
        |> put_flash(:info, "#{name} was deleted.")
        |> redirect(to: ~p"/admin/sandboxes")

      {:error, {:invalid, errors}} ->
        conn
        |> put_flash(:error, first_message(errors))
        |> redirect(to: ~p"/admin/sandboxes/#{id}/edit" <> "#delete")

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def assign_owner(conn, %{"id" => id} = params) do
    username = params |> form_params("owner") |> Map.get("username")
    result = AssignSandboxOwner.call(conn.assigns.viewer, id, username)
    finish(conn, result, ~p"/admin/sandboxes/#{id}/edit", &"#{&1} now owns this sandbox.")
  end

  def remove_owner(conn, %{"id" => id}) do
    result = RemoveSandboxOwner.call(conn.assigns.viewer, id)
    finish(conn, result, ~p"/admin/sandboxes/#{id}/edit", "The owner was removed.")
  end

  def toggle_suspension(conn, %{"id" => id}) do
    result = ToggleOwnerSuspension.call(conn.assigns.viewer, id)
    finish(conn, result, ~p"/admin/sandboxes/#{id}/edit", &suspension_message/1)
  end

  def delete_screenshot(conn, %{"id" => id, "screenshot_id" => screenshot_id}) do
    result = DeleteSandboxScreenshot.call(conn.assigns.viewer, id, screenshot_id)
    finish(conn, result, ~p"/admin/sandboxes/#{id}/edit", "Screenshot deleted.")
  end

  defp render_new(conn, values, errors) do
    conn
    |> put_page(page_title: "Add a sandbox")
    |> render(:new, form: form_for(values, "sandbox", errors), errors: errors)
  end

  defp rerender_edit(conn, id, form, errors) do
    case FetchSandboxEditor.call(conn.assigns.viewer, id) do
      {:ok, editor} ->
        values =
          Map.merge(ListingFields.to_params(editor.sandbox), Map.drop(form, ["icon", "banner"]))

        conn
        |> put_status(422)
        |> render_edit(editor, values, errors)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp render_edit(conn, editor, values, errors) do
    conn
    |> put_page(page_title: "Edit #{editor.sandbox.name}")
    |> render(:edit,
      editor: editor,
      form: form_for(values, "sandbox", errors),
      owner_form: form_for(%{"username" => ""}, "owner"),
      errors: errors
    )
  end

  defp suspension_message(true),
    do:
      "Publishing suspended. The owner can still edit the sandbox but cannot post updates or jobs."

  defp suspension_message(false), do: "Publishing restored."
end
