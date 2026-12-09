defmodule OpenSbc.Directory.Application.Admin.UpdateSandbox do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Admin.AdminSandboxRepository
  alias OpenSbc.Directory.Domain.Admin.{EditHistory, ListingFields}
  alias OpenSbc.Media.Application.StoreImage
  alias OpenSbc.Site.Domain.Admin.{Input, UploadMessage}

  @images [
    {:icon, :sandbox_icon, :icon_media_id},
    {:banner, :sandbox_banner, :banner_media_id}
  ]

  @type uploads :: %{optional(:icon) => Path.t() | nil, optional(:banner) => Path.t() | nil}

  @spec call(Viewer.t() | nil, term(), map(), uploads()) ::
          {:ok, :saved | :unchanged}
          | {:error, :forbidden | :not_found | {:invalid, ListingFields.errors()}}
  def call(viewer, id, params, uploads) when is_map(params) and is_map(uploads) do
    repository = AdminSandboxRepository.impl()

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, editor} <- repository.editor(id),
         {:ok, attrs} <- ListingFields.parse(params),
         :ok <- free_name(repository, editor.sandbox, attrs.name),
         {:ok, image_changes, image_tokens} <- store_images(uploads) do
      {changes, tokens} = EditHistory.changes(editor.sandbox, attrs)
      save(repository, id, Map.merge(changes, image_changes), tokens ++ image_tokens, viewer.id)
    end
  end

  defp save(_repository, _id, _changes, [], _actor_id), do: {:ok, :unchanged}

  defp save(repository, id, changes, tokens, actor_id) do
    with :ok <- repository.update(id, changes, EditHistory.join(tokens), actor_id) do
      {:ok, :saved}
    end
  end

  defp free_name(repository, sandbox, name) do
    if name != sandbox.name and repository.name_taken?(name, sandbox.id),
      do: {:error, {:invalid, [name: "Another sandbox already uses this name."]}},
      else: :ok
  end

  defp store_images(uploads) do
    Enum.reduce_while(@images, {:ok, %{}, []}, fn {key, slot, column}, {:ok, changes, tokens} ->
      case Map.get(uploads, key) do
        nil ->
          {:cont, {:ok, changes, tokens}}

        path ->
          case StoreImage.call(path, slot) do
            {:ok, image} ->
              {:cont, {:ok, Map.put(changes, column, image.id), tokens ++ [Atom.to_string(key)]}}

            {:error, reason} ->
              {:halt, {:error, {:invalid, [{key, UploadMessage.text(key, reason)}]}}}
          end
      end
    end)
  end
end
