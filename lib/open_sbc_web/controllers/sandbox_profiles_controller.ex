defmodule OpenSbcWeb.SandboxProfilesController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Profiles.Application.{AddSandboxProfile, SaveSandboxProfiles, ShowSandboxProfiles}

  def edit(conn, _params) do
    render_edit(conn, [])
  end

  def update(conn, %{"intent" => "add"} = params) do
    added = section(params, "add")

    case AddSandboxProfile.call(
           conn.assigns.viewer,
           Map.get(added, "sandbox_id"),
           profile_form(added)
         ) do
      {:ok, sandbox} ->
        conn
        |> put_flash(:info, "#{sandbox.name} added.")
        |> redirect(to: ~p"/settings/sandboxes")

      {:error, {:invalid, errors}} ->
        conn
        |> put_status(:unprocessable_entity)
        |> render_edit(added: added, add_errors: messages(errors))
    end
  end

  def update(conn, params) do
    submitted =
      for {sandbox_id, %{} = fields} <- section(params, "sandboxes"),
          into: %{},
          do: {sandbox_id, row_form(fields)}

    case SaveSandboxProfiles.call(conn.assigns.viewer, submitted) do
      {:ok, _changed} ->
        conn
        |> put_flash(:info, "Sandboxes saved.")
        |> redirect(to: ~p"/settings/sandboxes")

      {:error, {:invalid, errors}} ->
        conn
        |> put_status(:unprocessable_entity)
        |> render_edit(submitted: submitted, save_errors: messages(errors))
    end
  end

  defp render_edit(conn, state) do
    {:ok, page} = ShowSandboxProfiles.call(conn.assigns.viewer)

    conn
    |> put_page(page_title: "Your sandboxes")
    |> render(:edit,
      listed: page.listed,
      choices: page.choices,
      submitted: Keyword.get(state, :submitted, %{}),
      save_errors: Keyword.get(state, :save_errors, []),
      add_errors: Keyword.get(state, :add_errors, []),
      list_form: form_for(%{}, "sandboxes"),
      add_form: form_for(Keyword.get(state, :added, %{}), "add")
    )
  end

  defp section(params, name) do
    case Map.get(params, name) do
      %{} = fields -> fields
      _missing -> %{}
    end
  end

  defp row_form(fields),
    do: Map.put(profile_form(fields), :clear, Map.get(fields, "clear") == "true")

  defp profile_form(fields) do
    %{
      favourite: Map.get(fields, "favourite") == "true",
      username: Map.get(fields, "username"),
      url: Map.get(fields, "url")
    }
  end

  defp messages(errors), do: Enum.map(errors, fn {_field, message} -> message end)
end
