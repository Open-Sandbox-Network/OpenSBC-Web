defmodule OpenSbcWeb.ProfileController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Input.Domain.Excerpt
  alias OpenSbc.Profiles.Application.ShowProfile
  alias OpenSbc.Profiles.Domain.Profile

  def show(conn, %{"username" => username}) do
    case ShowProfile.call(username, conn.assigns.viewer) do
      {:ok, %{profile: %Profile{username: canonical}}} when canonical != username ->
        conn
        |> put_status(:moved_permanently)
        |> redirect(to: ~p"/users/#{canonical}")

      {:ok, page} ->
        conn
        |> put_page(
          page_title: Profile.name(page.profile),
          page_description: description(page.profile),
          section: :index,
          canonical_path: ~p"/users/#{page.profile.username}",
          og_type: "profile",
          flush: true
        )
        |> render(:show, page)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp description(profile) do
    case Excerpt.from_markdown(profile.bio, 200) do
      "" -> "#{Profile.name(profile)} on the OpenSBC Index."
      excerpt -> excerpt
    end
  end
end
