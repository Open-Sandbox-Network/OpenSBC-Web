defmodule OpenSbcWeb.VouchController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Profiles.Application.{VouchForMember, WithdrawVouch}
  alias OpenSbc.Profiles.Domain.Profile

  def create(conn, %{"username" => username}) do
    case VouchForMember.call(conn.assigns.viewer, username) do
      {:ok, target} ->
        back_to_profile(conn, target, "You vouched for #{Profile.name(target)}.")

      {:error, {:refused, message}} ->
        conn
        |> put_flash(:error, message)
        |> redirect(to: ~p"/users/#{username}")

      {:error, :rate_limited} ->
        conn
        |> put_flash(
          :error,
          "You have changed vouches many times in a short while. Try again later."
        )
        |> redirect(to: ~p"/users/#{username}")

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def delete(conn, %{"username" => username}) do
    case WithdrawVouch.call(conn.assigns.viewer, username) do
      {:ok, target} ->
        back_to_profile(conn, target, "You withdrew your vouch for #{Profile.name(target)}.")

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp back_to_profile(conn, target, message) do
    conn
    |> put_flash(:info, message)
    |> redirect(to: ~p"/users/#{target.username}")
  end
end
