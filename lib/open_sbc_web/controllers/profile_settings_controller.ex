defmodule OpenSbcWeb.ProfileSettingsController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Profiles.Application.{ShowProfileSettings, UpdateProfile}

  @fields ~w(display_name bio avatar banner avatar_from_sandbox clear_avatar clear_banner)

  def edit(conn, _params) do
    {:ok, settings} = ShowProfileSettings.call(conn.assigns.viewer)

    form =
      form_for(
        %{"display_name" => settings.display_name || "", "bio" => settings.bio || ""},
        "profile"
      )

    render_edit(conn, settings, form)
  end

  def update(conn, params) do
    viewer = conn.assigns.viewer
    submitted = profile_params(params)

    case UpdateProfile.call(viewer, attributes(submitted)) do
      {:ok, username} ->
        conn
        |> put_flash(:info, "Profile saved.")
        |> redirect(to: ~p"/users/#{username}")

      {:error, {:invalid, errors}} ->
        {:ok, settings} = ShowProfileSettings.call(viewer)

        conn
        |> put_status(:unprocessable_entity)
        |> render_edit(settings, form_for(redisplayable(submitted), "profile", errors))

      {:error, :rate_limited} ->
        conn
        |> put_flash(
          :error,
          "You have saved your profile many times in a short while. Try again in a few minutes."
        )
        |> redirect(to: ~p"/settings/profile")
    end
  end

  defp render_edit(conn, settings, form) do
    conn
    |> put_page(page_title: "Profile settings")
    |> render(:edit,
      form: form,
      settings: settings,
      username: conn.assigns.viewer.username
    )
  end

  defp profile_params(%{"profile" => %{} = profile}), do: Map.take(profile, @fields)
  defp profile_params(_params), do: %{}

  defp attributes(submitted) do
    %{
      display_name: submitted["display_name"],
      bio: submitted["bio"],
      avatar_upload: upload_path(submitted["avatar"]),
      banner_upload: upload_path(submitted["banner"]),
      avatar_from_sandbox: sandbox_id(submitted["avatar_from_sandbox"]),
      clear_avatar: submitted["clear_avatar"] == "true",
      clear_banner: submitted["clear_banner"] == "true"
    }
  end

  defp upload_path(%Plug.Upload{path: path, filename: filename})
       when is_binary(filename) and filename != "",
       do: path

  defp upload_path(_value), do: nil

  defp sandbox_id(value) when is_binary(value) do
    case Integer.parse(value) do
      {id, ""} when id > 0 and id < 2_147_483_648 -> id
      _invalid -> nil
    end
  end

  defp sandbox_id(_value), do: nil

  defp redisplayable(submitted) do
    Map.new(submitted, fn
      {key, value} when is_binary(value) -> {key, value}
      {key, _value} -> {key, ""}
    end)
  end
end
