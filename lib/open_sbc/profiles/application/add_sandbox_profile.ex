defmodule OpenSbc.Profiles.Application.AddSandboxProfile do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Domain.RecordId
  alias OpenSbc.Profiles.Application.SandboxProfileRepository
  alias OpenSbc.Profiles.Domain.SandboxProfile

  @spec call(Viewer.t(), term(), SandboxProfile.form()) ::
          {:ok, SandboxProfileRepository.choice()}
          | {:error, {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, sandbox_id, form) do
    repository = SandboxProfileRepository.impl()

    with {:ok, sandbox} <- chosen_sandbox(repository, sandbox_id),
         :ok <- not_listed(repository, viewer.id, sandbox),
         {:ok, entry} <- entry(sandbox, form) do
      :ok = repository.apply_changes(viewer.id, [{:put, entry}])
      {:ok, sandbox}
    end
  end

  defp chosen_sandbox(_repository, sandbox_id) when sandbox_id in [nil, ""],
    do: invalid(:sandbox_id, "Choose a sandbox to add.")

  defp chosen_sandbox(repository, sandbox_id) do
    with {:ok, id} <- RecordId.parse(sandbox_id),
         {:ok, sandbox} <- repository.published_sandbox(id) do
      {:ok, sandbox}
    else
      {:error, :not_found} ->
        invalid(:sandbox_id, "That sandbox is no longer listed. Choose another one.")
    end
  end

  defp not_listed(repository, user_id, sandbox) do
    if repository.entry_exists?(user_id, sandbox.id),
      do: invalid(:sandbox_id, "#{sandbox.name} is already in your list. Change it there."),
      else: :ok
  end

  defp entry(sandbox, form) do
    case SandboxProfile.from_form(sandbox.id, sandbox.name, form) do
      {:ok, %SandboxProfile{} = entry} ->
        {:ok, entry}

      {:ok, nil} ->
        invalid(
          :favourite,
          "Mark #{sandbox.name} as a favourite, or add your in-game name or profile link."
        )

      {:error, messages} ->
        {:error, {:invalid, Enum.map(messages, &{:sandbox, &1})}}
    end
  end

  defp invalid(field, message), do: {:error, {:invalid, [{field, message}]}}
end
