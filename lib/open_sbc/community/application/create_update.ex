defmodule OpenSbc.Community.Application.CreateUpdate do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{AuthorisePosting, StoreUpdateCover, UpdateRepository}
  alias OpenSbc.Community.Domain.{SandboxAuthority, Update}
  alias OpenSbc.Directory.Application.RecordOwnerActivity

  @spec call(String.t(), Viewer.t() | nil, map(), Path.t() | nil) ::
          {:ok, %{sandbox: map(), update_id: pos_integer(), status: String.t()}}
          | {:error, :not_found | :forbidden | :rate_limited | {:invalid, list()}}
  def call(slug, viewer, params, cover_upload_path) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    with {:ok, sandbox} <- AuthorisePosting.call(slug, viewer),
         {:ok, fields} <- Update.validate(params),
         :ok <- check_cooldown(sandbox.id, viewer.id, now),
         {:ok, cover_media_id} <- StoreUpdateCover.call(cover_upload_path),
         {:ok, update_id} <-
           UpdateRepository.impl().insert(
             Map.merge(fields, %{
               sandbox_id: sandbox.id,
               author_id: viewer.id,
               cover_media_id: cover_media_id,
               published_at: Update.published_at(nil, fields.status, now)
             })
           ) do
      if SandboxAuthority.records_owner_activity?(sandbox) do
        RecordOwnerActivity.call(
          viewer,
          sandbox.id,
          Update.creation_action(fields.status),
          "update",
          update_id
        )
      end

      {:ok, %{sandbox: sandbox, update_id: update_id, status: fields.status}}
    end
  end

  defp check_cooldown(sandbox_id, author_id, now) do
    latest = UpdateRepository.impl().latest_created_at(sandbox_id, author_id)
    if Update.cooling_down?(latest, now), do: {:error, :rate_limited}, else: :ok
  end
end
