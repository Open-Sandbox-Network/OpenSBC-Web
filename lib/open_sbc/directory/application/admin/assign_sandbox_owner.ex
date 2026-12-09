defmodule OpenSbc.Directory.Application.Admin.AssignSandboxOwner do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Admin.AdminSandboxRepository
  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Records.Application.LogOwnershipChange
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term(), term()) ::
          {:ok, String.t()}
          | {:error, :forbidden | :not_found | {:invalid, [{:username, String.t()}]}}
  def call(viewer, id, username) do
    username = Text.line(username)

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         :ok <- check_username(username) do
      now = DateTime.utc_now(:second)

      case AdminSandboxRepository.impl().assign_owner(id, username, viewer.id, now) do
        {:ok, assigned} ->
          :ok = LogOwnershipChange.call(id, {:assigned, assigned}, viewer.id, now)
          {:ok, assigned}

        {:error, :unknown_user} ->
          unknown_user()

        {:error, :not_found} ->
          {:error, :not_found}
      end
    end
  end

  defp check_username(""), do: {:error, {:invalid, [username: "Enter a username."]}}

  defp check_username(username) do
    if Text.too_long?(username, 64), do: unknown_user(), else: :ok
  end

  defp unknown_user, do: {:error, {:invalid, [username: "No account has that username."]}}
end
