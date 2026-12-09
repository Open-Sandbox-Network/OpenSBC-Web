defmodule OpenSbc.Profiles.Application.SaveSandboxProfiles do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Profiles.Application.SandboxProfileRepository
  alias OpenSbc.Profiles.Domain.SandboxProfile

  @type row_form :: %{favourite: boolean(), username: term(), url: term(), clear: boolean()}

  @spec call(Viewer.t(), %{String.t() => row_form()}) ::
          {:ok, non_neg_integer()} | {:error, {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, submitted) when is_map(submitted) do
    repository = SandboxProfileRepository.impl()

    results =
      viewer.id
      |> repository.listed_entries()
      |> Enum.flat_map(fn listed ->
        case Map.get(submitted, Integer.to_string(listed.sandbox.id)) do
          %{} = form -> [{listed, wanted(listed, form)}]
          nil -> []
        end
      end)

    case Enum.flat_map(results, &messages/1) do
      [] -> save(repository, viewer.id, results)
      messages -> {:error, {:invalid, Enum.map(messages, &{:sandboxes, &1})}}
    end
  end

  defp wanted(_listed, %{clear: true}), do: {:ok, nil}
  defp wanted(%{sandbox: %{published: false}, entry: entry}, _form), do: {:ok, entry}

  defp wanted(%{sandbox: sandbox}, form),
    do: SandboxProfile.from_form(sandbox.id, sandbox.name, form)

  defp save(repository, user_id, results) do
    changes =
      Enum.flat_map(results, fn {listed, {:ok, wanted}} ->
        case SandboxProfile.change(listed.entry, wanted, listed.sandbox.id) do
          :none -> []
          change -> [change]
        end
      end)

    :ok = repository.apply_changes(user_id, changes)
    {:ok, length(changes)}
  end

  defp messages({_listed, {:error, messages}}), do: messages
  defp messages({_listed, {:ok, _entry}}), do: []
end
