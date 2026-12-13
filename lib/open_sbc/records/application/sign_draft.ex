defmodule OpenSbc.Records.Application.SignDraft do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{ConfirmIdentity, StartPasskeyConfirmation}
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Records.Application.{DraftActions, DraftRepository, ShowDraft}
  alias OpenSbc.Records.Domain.{Draft, Entry, Transfer}

  @type outcome ::
          {:entry, Entry.t()} | {:transfer_started, Transfer.t()} | {:deleted, Entry.t()}
  @type failure ::
          :not_found
          | :forbidden
          | :rate_limited
          | :invalid_code
          | :no_authenticator
          | :expired
          | :rejected
          | :no_passkey
          | :owner_changed
          | :already_pending
          | {:invalid, [{atom(), String.t()}]}

  @spec start_passkey(Viewer.t(), String.t(), String.t(), map(), DateTime.t()) ::
          {:ok, %{challenge: term(), options: map()}} | {:error, failure()}
  def start_passkey(%Viewer{} = viewer, token, rp_id, client, now) do
    with {:ok, _draft} <- ShowDraft.fetch(viewer, token, now) do
      StartPasskeyConfirmation.call(viewer, rp_id, client)
    end
  end

  @spec with_code(Viewer.t(), String.t(), term(), map(), DateTime.t()) ::
          {:ok, outcome()} | {:error, failure()}
  def with_code(%Viewer{} = viewer, token, code, client, now) do
    with {:ok, draft} <- ShowDraft.fetch(viewer, token, now),
         :ok <- ConfirmIdentity.with_code(viewer, code, client) do
      complete(viewer, draft, now)
    end
  end

  @spec with_passkey(Viewer.t(), String.t(), term(), map(), map(), map(), DateTime.t()) ::
          {:ok, outcome()} | {:error, failure()}
  def with_passkey(%Viewer{} = viewer, token, challenge, input, relying_party, client, now) do
    with {:ok, draft} <- ShowDraft.fetch(viewer, token, now),
         :ok <- ConfirmIdentity.with_passkey(viewer, challenge, input, relying_party, client) do
      complete(viewer, draft, now)
    end
  end

  defp complete(viewer, %Draft{} = draft, now) do
    result = DraftActions.perform(viewer, draft, now)
    :ok = DraftRepository.impl().delete(draft.token_digest)
    result
  end
end
