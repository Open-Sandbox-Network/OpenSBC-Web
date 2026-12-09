defmodule OpenSbc.Records.Application.StartTransfer do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Records.Application.{DraftRepository, TransferRepository}
  alias OpenSbc.Records.Domain.{Draft, Transfer}

  @spec call(Viewer.t() | nil, String.t(), map(), DateTime.t()) ::
          {:ok, String.t()}
          | {:error,
             :not_found | :forbidden | :already_pending | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, slug, params, %DateTime{} = now) when is_map(params) do
    repository = TransferRepository.impl()

    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         true <- SandboxSummary.active_owner_id(sandbox) == viewer.id || {:error, :forbidden},
         :ok <- no_open_transfer(repository, sandbox.id, now),
         {:ok, request} <- Transfer.validate_request(params),
         {:ok, recipient} <- recipient(repository, request.username, viewer) do
      {token, draft} =
        Draft.new(
          viewer.id,
          sandbox.id,
          :transfer_start,
          %{
            "to_user_id" => recipient.id,
            "to_username" => recipient.username,
            "message" => request.message
          },
          now
        )

      :ok = DraftRepository.impl().save(draft)
      {:ok, token}
    end
  end

  def call(nil, _slug, _params, _now), do: {:error, :forbidden}

  defp no_open_transfer(repository, sandbox_id, now) do
    case repository.open_for_sandbox(sandbox_id, now) do
      nil -> :ok
      _open -> {:error, :already_pending}
    end
  end

  defp recipient(repository, username, %Viewer{id: user_id}) do
    case repository.user_by_username(username) do
      nil -> {:error, {:invalid, [username: "No account has that username."]}}
      %{id: ^user_id} -> {:error, {:invalid, [username: "You already own this sandbox."]}}
      recipient -> {:ok, recipient}
    end
  end
end
