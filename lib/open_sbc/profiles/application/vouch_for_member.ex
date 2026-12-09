defmodule OpenSbc.Profiles.Application.VouchForMember do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Profiles.Application.{ProfileRepository, VouchRepository}
  alias OpenSbc.Profiles.Domain.{Profile, VouchPolicy}
  alias OpenSbc.Protection.Application.CheckRate

  @hourly_actions 30

  @spec call(Viewer.t(), term()) ::
          {:ok, Profile.t()}
          | {:error, :not_found | :rate_limited | {:refused, String.t()}}
  def call(%Viewer{} = viewer, username) do
    with true <- Profile.plausible_username?(username) || {:error, :not_found},
         {:ok, target} <- ProfileRepository.impl().profile_by_username(username),
         :ok <- CheckRate.call("profile-vouch", viewer.id, @hourly_actions, 3600),
         :ok <- permit(viewer, target) do
      :ok = VouchRepository.impl().add(viewer.id, target.id)
      {:ok, target}
    end
  end

  defp permit(viewer, target) do
    vouches = VouchRepository.impl()

    if vouches.exists?(viewer.id, target.id) do
      :ok
    else
      now = DateTime.utc_now() |> DateTime.truncate(:second)

      facts = %{
        voucher_id: viewer.id,
        target_id: target.id,
        voucher_joined_at: ProfileRepository.impl().joined_at(viewer.id),
        given_in_window: vouches.given_since(viewer.id, VouchPolicy.window_start(now)),
        now: now
      }

      case VouchPolicy.check(facts) do
        :ok -> :ok
        {:error, message} -> {:error, {:refused, message}}
      end
    end
  end
end
