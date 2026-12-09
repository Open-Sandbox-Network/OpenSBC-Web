defmodule OpenSbc.Community.Application.ReviseUpdate do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{FetchManagedUpdate, StoreUpdateCover, UpdateRepository}
  alias OpenSbc.Community.Domain.{SandboxAuthority, Update}
  alias OpenSbc.Directory.Application.RecordOwnerActivity

  @spec call(String.t(), term(), Viewer.t() | nil, map(), Path.t() | nil) ::
          {:ok, %{sandbox: map(), update_id: pos_integer(), status: String.t()}}
          | {:error, :not_found | :forbidden | {:invalid, list()}}
  def call(slug, update_id, viewer, params, cover_upload_path) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    with {:ok, %{sandbox: sandbox, update: update}} <-
           FetchManagedUpdate.call(slug, update_id, viewer),
         {:ok, fields} <- Update.validate(params),
         {:ok, cover_media_id} <-
           revised_cover(update.cover_media_id, cover_upload_path, params["remove_cover"]),
         :ok <-
           UpdateRepository.impl().update(
             update.id,
             Map.merge(fields, %{
               cover_media_id: cover_media_id,
               published_at: Update.published_at(update.published_at, fields.status, now)
             })
           ) do
      if SandboxAuthority.records_owner_activity?(sandbox) do
        RecordOwnerActivity.call(viewer, sandbox.id, "edit_update", "update", update.id)
      end

      {:ok, %{sandbox: sandbox, update_id: update.id, status: fields.status}}
    end
  end

  defp revised_cover(current_media_id, upload_path, remove) do
    case StoreUpdateCover.call(upload_path) do
      {:ok, nil} -> {:ok, if(remove == "true", do: nil, else: current_media_id)}
      stored_or_error -> stored_or_error
    end
  end
end
