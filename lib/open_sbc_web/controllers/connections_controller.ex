defmodule OpenSbcWeb.ConnectionsController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Profiles.Application.{
    CompleteDiscordLink,
    ShowConnections,
    StartDiscordLink,
    UnlinkDiscord
  }

  alias OpenSbc.Profiles.Domain.{DiscordIdentity, DiscordLinkAttempt}
  alias OpenSbcWeb.ClientAddress

  @attempt_key "discord_link_attempt"

  def show(conn, _params) do
    render_page(conn, form_for(%{}, "source_link"))
  end

  def render_page(conn, source_link_form, status \\ :ok) do
    {:ok, connections} = ShowConnections.call(conn.assigns.viewer)

    conn
    |> put_status(status)
    |> put_view(html: OpenSbcWeb.ConnectionsHTML)
    |> put_page(page_title: "Connections")
    |> render(:show,
      discord: connections.discord,
      discord_available: discord_credentials() != nil,
      source_links: connections.source_links,
      source_link_limit: connections.source_link_limit,
      source_link_form: source_link_form
    )
  end

  def start_discord(conn, _params) do
    case StartDiscordLink.call(conn.assigns.viewer, discord_credentials(), discord_callback_url()) do
      {:ok, %{authorise_url: authorise_url, attempt: attempt}} ->
        conn
        |> put_session(@attempt_key, attempt_to_session(attempt))
        |> redirect(external: authorise_url)

      {:error, :not_configured} ->
        back_with_error(conn, "Discord linking is not available at the moment.")

      {:error, :rate_limited} ->
        back_with_error(conn, "You have tried to link Discord many times. Try again in an hour.")
    end
  end

  def discord_callback(conn, params) do
    attempt = conn |> get_session(@attempt_key) |> attempt_from_session()
    conn = delete_session(conn, @attempt_key)

    request = %{
      attempt: attempt,
      code: params["code"],
      state: params["state"],
      error: params["error"],
      credentials: discord_credentials(),
      redirect_uri: discord_callback_url(),
      ip: ClientAddress.ip(conn),
      user_agent: ClientAddress.user_agent(conn)
    }

    case CompleteDiscordLink.call(conn.assigns.viewer, request) do
      {:ok, identity} ->
        conn
        |> put_flash(:info, "Discord linked as #{DiscordIdentity.display_name(identity)}.")
        |> redirect(to: ~p"/settings/connections")

      {:error, reason} ->
        back_with_error(conn, discord_error(reason))
    end
  end

  def unlink_discord(conn, _params) do
    {:ok, :unlinked} =
      UnlinkDiscord.call(conn.assigns.viewer, %{
        ip: ClientAddress.ip(conn),
        user_agent: ClientAddress.user_agent(conn)
      })

    conn
    |> put_flash(:info, "Discord unlinked.")
    |> redirect(to: ~p"/settings/connections")
  end

  defp back_with_error(conn, message) do
    conn
    |> put_flash(:error, message)
    |> redirect(to: ~p"/settings/connections")
  end

  defp discord_credentials do
    with config when is_list(config) <- Application.get_env(:open_sbc, :discord),
         client_id when is_binary(client_id) and client_id != "" <- config[:client_id],
         client_secret when is_binary(client_secret) and client_secret != "" <-
           config[:client_secret] do
      %{client_id: client_id, client_secret: client_secret}
    else
      _missing -> nil
    end
  end

  defp discord_callback_url, do: url(~p"/settings/connections/discord/callback")

  defp attempt_to_session(%DiscordLinkAttempt{} = attempt) do
    %{
      "state" => attempt.state,
      "user_id" => attempt.user_id,
      "expires_at" => DateTime.to_unix(attempt.expires_at)
    }
  end

  defp attempt_from_session(%{"state" => state, "user_id" => user_id, "expires_at" => expires_at})
       when is_binary(state) and is_integer(user_id) and is_integer(expires_at) do
    case DateTime.from_unix(expires_at) do
      {:ok, expires_at} ->
        %DiscordLinkAttempt{state: state, user_id: user_id, expires_at: expires_at}

      {:error, _reason} ->
        nil
    end
  end

  defp attempt_from_session(_value), do: nil

  defp discord_error(:not_configured), do: "Discord linking is not available at the moment."
  defp discord_error(:cancelled), do: "Discord linking was cancelled."
  defp discord_error(:missing_code), do: "Discord did not finish linking. Try again."
  defp discord_error(:expired_attempt), do: "That link attempt expired. Try again."
  defp discord_error(:code_rejected), do: "Discord did not accept the request. Try again."

  defp discord_error(:profile_unreadable),
    do: "We could not read your Discord profile. Try again."

  defp discord_error(:unexpected_profile),
    do: "Discord sent a profile we could not use. Try again later."

  defp discord_error(:unreachable), do: "We could not reach Discord. Try again in a moment."

  defp discord_error(:taken),
    do: "That Discord account is already linked to another OpenSBC account."
end
