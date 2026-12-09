defmodule OpenSbcWeb.Admin.TechnologyController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.Technologies.Application.Admin.{
    CreateTechnology,
    DeleteTechnology,
    FetchTechnologyEditor,
    ListCatalogue,
    UpdateTechnology
  }

  alias OpenSbcWeb.AdminComponents

  def index(conn, params), do: render_index(conn, params["q"], %{"name" => ""}, [])

  def create(conn, params) do
    form = form_params(params, "technology")

    case CreateTechnology.call(conn.assigns.viewer, form, upload_path(form["icon"])) do
      {:ok, name} ->
        conn
        |> put_flash(:info, "#{name} was added to the catalogue.")
        |> redirect(to: ~p"/admin/technologies")

      {:error, {:invalid, errors}} ->
        conn
        |> put_status(422)
        |> render_index(params["q"], Map.drop(form, ["icon"]), errors)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def edit(conn, %{"id" => id}), do: render_edit(conn, id, nil, [])

  def update(conn, %{"id" => id} = params) do
    form = form_params(params, "technology")

    case UpdateTechnology.call(conn.assigns.viewer, id, form, upload_path(form["icon"])) do
      {:ok, name} ->
        conn
        |> put_flash(:info, "#{name} was saved.")
        |> redirect(to: ~p"/admin/technologies/#{id}/edit")

      {:error, {:invalid, errors}} ->
        conn
        |> put_status(422)
        |> render_edit(id, Map.drop(form, ["icon"]), errors)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def delete(conn, %{"id" => id}) do
    case DeleteTechnology.call(conn.assigns.viewer, id) do
      {:ok, name} ->
        conn
        |> put_flash(:info, "#{name} was removed from the catalogue.")
        |> redirect(to: ~p"/admin/technologies")

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp render_index(conn, query, values, errors) do
    case ListCatalogue.call(conn.assigns.viewer, query) do
      {:ok, catalogue} ->
        conn
        |> put_page(page_title: "Technologies")
        |> render(:index,
          catalogue: catalogue,
          form: form_for(values, "technology", errors),
          selected: AdminComponents.selected_ids(values["category_ids"]),
          errors: errors
        )

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  defp render_edit(conn, id, values, errors) do
    case FetchTechnologyEditor.call(conn.assigns.viewer, id) do
      {:ok, editor} ->
        values = values || %{"name" => editor.technology.name}

        selected =
          if errors == [],
            do: editor.technology.category_ids,
            else: AdminComponents.selected_ids(values["category_ids"])

        conn
        |> put_page(page_title: "Edit #{editor.technology.name}")
        |> render(:edit,
          editor: editor,
          form: form_for(values, "technology", errors),
          selected: selected,
          errors: errors
        )

      {:error, reason} ->
        refuse(conn, reason)
    end
  end
end
