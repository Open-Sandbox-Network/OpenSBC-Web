defmodule OpenSbc.Policies.Application.ComparePolicyVersions do
  @moduledoc false

  alias OpenSbc.Policies.Application.PolicyRepository
  alias OpenSbc.Policies.Domain.{PolicyKind, PolicyVersion, TextDiff}

  @type comparison :: %{
          kind: PolicyKind.t(),
          before: PolicyVersion.t(),
          current: PolicyVersion.t(),
          versions: [PolicyRepository.version_summary()],
          changes: [TextDiff.change()],
          summary: %{added: non_neg_integer(), removed: non_neg_integer()}
        }

  @spec call(pos_integer(), term(), term(), term()) :: {:ok, comparison()} | {:error, :not_found}
  def call(sandbox_id, kind_param, from_param, to_param) do
    repository = PolicyRepository.impl()

    with kind when not is_nil(kind) <- PolicyKind.from_param(kind_param),
         %{id: source_id} <- repository.source(sandbox_id, kind),
         [_newest, _older | _rest] = versions <- repository.versions(source_id),
         {:ok, current} <- pick(repository, versions, to_param, hd(versions).id, source_id),
         {:ok, before} <-
           pick(repository, versions, from_param, previous_id(versions, current.id), source_id) do
      changes = TextDiff.lines(before.text, current.text)

      {:ok,
       %{
         kind: kind,
         before: before,
         current: current,
         versions: versions,
         changes: changes,
         summary: TextDiff.summary(changes)
       }}
    else
      _missing -> {:error, :not_found}
    end
  end

  defp previous_id(versions, current_id) do
    versions
    |> Enum.drop_while(&(&1.id != current_id))
    |> Enum.at(1, List.last(versions))
    |> Map.fetch!(:id)
  end

  defp pick(repository, versions, param, default_id, source_id) do
    id =
      case param && Integer.parse(to_string(param)) do
        {value, ""} -> value
        _none -> default_id
      end

    with true <- Enum.any?(versions, &(&1.id == id)),
         %PolicyVersion{source_id: ^source_id} = version <- repository.version(id) do
      {:ok, version}
    else
      _missing -> {:error, :not_found}
    end
  end
end
