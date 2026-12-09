defmodule OpenSbc.Policies.Application.ShowPolicies do
  @moduledoc false

  alias OpenSbc.Policies.Application.PolicyRepository
  alias OpenSbc.Policies.Domain.{PolicyKind, PolicySource, PolicyVersion}

  @notice_days 30

  @type policy :: %{
          kind: PolicyKind.t(),
          source: PolicySource.t() | nil,
          latest: PolicyVersion.t() | nil,
          versions: [PolicyRepository.version_summary()]
        }

  @spec call(pos_integer()) :: [policy()]
  def call(sandbox_id) do
    repository = PolicyRepository.impl()
    sources = Map.new(repository.sources(sandbox_id), &{&1.kind, &1})

    Enum.map(PolicyKind.all(), fn kind ->
      source = Map.get(sources, kind)
      versions = if source, do: repository.versions(source.id), else: []

      latest =
        with [newest | _older] <- versions,
             do: repository.version(newest.id),
             else: (_none -> nil)

      %{kind: kind, source: source, latest: latest, versions: versions}
    end)
  end

  @spec recent_changes(pos_integer(), DateTime.t()) ::
          [%{kind: PolicyKind.t(), changed_at: DateTime.t()}]
  def recent_changes(sandbox_id, %DateTime{} = now) do
    since = DateTime.add(now, -@notice_days, :day)

    sandbox_id
    |> PolicyRepository.impl().sources()
    |> Enum.filter(&(&1.last_changed_at && DateTime.compare(&1.last_changed_at, since) == :gt))
    |> Enum.map(&%{kind: &1.kind, changed_at: &1.last_changed_at})
  end
end
