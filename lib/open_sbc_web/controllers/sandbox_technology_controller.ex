defmodule OpenSbcWeb.SandboxTechnologyController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.TechnologyComponents, only: [technology_count_text: 1]

  alias OpenSbc.Technologies.Application.{
    AssignTechnology,
    ImportWappalyzerExport,
    LabelCategory,
    RemoveTechnology,
    ShowSandboxStack
  }

  @skipped_names_shown 5

  def index(conn, %{"slug" => slug}), do: render_stack(conn, slug)

  def create(conn, %{"slug" => slug} = params) do
    attributes = form_params(params, "assignment")

    case AssignTechnology.call(conn.assigns.viewer, slug, attributes) do
      {:ok, result} ->
        done(conn, slug, assigned_message(result))

      {:error, {:invalid, errors}} ->
        render_stack(
          conn,
          slug,
          [assignment_form: error_form(attributes, "assignment", errors)],
          :unprocessable_entity
        )

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def delete(conn, %{"slug" => slug, "id" => id}) do
    case RemoveTechnology.call(conn.assigns.viewer, slug, id) do
      {:ok, removed} -> done(conn, slug, removed_message(removed))
      {:error, reason} -> refuse(conn, reason)
    end
  end

  def import(conn, %{"slug" => slug} = params) do
    attributes = form_params(params, "stack_import")

    case ImportWappalyzerExport.call(conn.assigns.viewer, slug, upload_path(attributes["export"])) do
      {:ok, result} ->
        done(conn, slug, imported_message(result))

      {:error, {:invalid, errors}} ->
        render_stack(
          conn,
          slug,
          [stack_import_form: error_form(%{}, "stack_import", errors)],
          :unprocessable_entity
        )

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def label(conn, %{"slug" => slug} = params) do
    attributes = form_params(params, "category_label")

    case LabelCategory.call(conn.assigns.viewer, slug, attributes) do
      {:ok, labelled} ->
        done(conn, slug, labelled_message(labelled))

      {:error, {:invalid, errors}} ->
        render_stack(
          conn,
          slug,
          [category_label_form: error_form(attributes, "category_label", errors)],
          :unprocessable_entity
        )

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def render_stack(conn, slug, overrides \\ [], status \\ :ok) do
    case ShowSandboxStack.call(slug, conn.assigns.viewer) do
      {:ok, page} ->
        sandbox = page.sandbox

        conn
        |> put_status(status)
        |> put_view(html: OpenSbcWeb.SandboxTechnologyHTML)
        |> put_page(
          page_title: "Technologies used by #{sandbox.name}",
          page_description: "The technology stack of #{sandbox.name}.",
          section: :index,
          canonical_path: "/sandboxes/#{sandbox.slug}/technologies"
        )
        |> assign(:captcha, page.can_suggest)
        |> render(:index, Keyword.merge(default_assigns(page), overrides))

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def error_form(attributes, name, errors) do
    error_fields = Map.new(errors, fn {field, _message} -> {Atom.to_string(field), ""} end)

    attributes
    |> Map.filter(fn {_field, value} -> is_binary(value) end)
    |> then(&Map.merge(error_fields, &1))
    |> form_for(name, errors)
  end

  def form_params(params, name) do
    case params[name] do
      %{} = attributes when not is_struct(attributes) -> attributes
      _missing -> %{}
    end
  end

  defp default_assigns(page) do
    [
      sandbox: page.sandbox,
      page: page,
      assignment_form: form_for(%{}, "assignment"),
      category_label_form: form_for(%{}, "category_label"),
      stack_import_form: form_for(%{}, "stack_import"),
      suggestion_form: form_for(%{}, "suggestion"),
      suggestion_alert: nil
    ]
  end

  defp done(conn, slug, message) do
    conn
    |> put_flash(:info, message)
    |> redirect(to: ~p"/sandboxes/#{slug}/technologies")
  end

  defp refuse(conn, :forbidden), do: forbidden(conn)
  defp refuse(conn, :not_found), do: not_found(conn)

  defp upload_path(%Plug.Upload{path: path}), do: path
  defp upload_path(_missing), do: nil

  defp assigned_message(%{outcome: :already_listed, technology: technology}),
    do: "#{technology.name} is already listed."

  defp assigned_message(%{technology: technology, categories: []}),
    do: "Added #{technology.name}."

  defp assigned_message(%{technology: technology, categories: categories}),
    do: "Added #{technology.name} under #{Enum.map_join(categories, " and ", & &1.name)}."

  defp removed_message(%{technology_name: name, category_name: nil}), do: "Removed #{name}."

  defp removed_message(%{technology_name: name, category_name: category}),
    do: "Removed #{name} from #{category}."

  defp labelled_message(%{category: category, label: nil}),
    do: "Removed the label from #{category.name}."

  defp labelled_message(%{category: category, label: label}),
    do: "Labelled #{category.name} as #{label}."

  defp imported_message(result) do
    source = if result.url == "", do: "the export", else: result.url

    [
      "Added #{technology_count_text(result.attached)} from #{source}",
      result.created > 0 && " (#{result.created} new to the catalogue)",
      ".",
      already_listed_note(result.already_listed),
      skipped_note(result.skipped)
    ]
    |> Enum.filter(&is_binary/1)
    |> Enum.join()
  end

  defp already_listed_note(0), do: nil
  defp already_listed_note(1), do: " One was already listed."
  defp already_listed_note(count), do: " #{count} were already listed."

  defp skipped_note([]), do: nil

  defp skipped_note(names) do
    shown = names |> Enum.take(@skipped_names_shown) |> Enum.join(", ")
    more = if length(names) > @skipped_names_shown, do: " and others", else: ""
    noun = if length(names) == 1, do: "name", else: "names"

    " Skipped #{length(names)} #{noun} that are not in the catalogue: #{shown}#{more}. " <>
      "You can suggest them below."
  end
end
