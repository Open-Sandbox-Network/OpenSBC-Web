defmodule OpenSbc.Profiles.Application.WithdrawVouch do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Profiles.Application.{ProfileRepository, VouchRepository}
  alias OpenSbc.Profiles.Domain.Profile

  @spec call(Viewer.t(), term()) :: {:ok, Profile.t()} | {:error, :not_found}
  def call(%Viewer{} = viewer, username) do
    with true <- Profile.plausible_username?(username) || {:error, :not_found},
         {:ok, target} <- ProfileRepository.impl().profile_by_username(username) do
      :ok = VouchRepository.impl().remove(viewer.id, target.id)
      {:ok, target}
    end
  end
end
