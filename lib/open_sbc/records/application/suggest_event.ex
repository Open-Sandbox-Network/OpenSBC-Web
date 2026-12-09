defmodule OpenSbc.Records.Application.SuggestEvent do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Records.Application.{RecordRepository, SuggestionRepository}
  alias OpenSbc.Records.Domain.EntryRules

  @pending_limit 5

  @spec call(Viewer.t() | nil, String.t(), map(), DateTime.t()) ::
          {:ok, String.t()}
          | {:error, :not_found | :forbidden | :too_many | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{suggestions_banned: false} = viewer, slug, params, %DateTime{} = now)
      when is_map(params) do
    repository = SuggestionRepository.impl()

    with %{id: sandbox_id, slug: slug} <-
           RecordRepository.impl().sandbox_by_slug(slug) || {:error, :not_found},
         :ok <- within_limit(repository, sandbox_id, viewer.id),
         {:ok, input} <-
           EntryRules.validate(
             Map.put(params, "kind", "event"),
             %{last_sequence: nil, shut_down: false},
             DateTime.to_date(now)
           ) do
      :ok =
        repository.add(
          %{
            sandbox_id: sandbox_id,
            user_id: viewer.id,
            title: input.title,
            body: input.body,
            occurred_on: input.occurred_on
          },
          now
        )

      {:ok, slug}
    end
  end

  def call(_viewer, _slug, _params, _now), do: {:error, :forbidden}

  defp within_limit(repository, sandbox_id, user_id) do
    if repository.pending_count_for(sandbox_id, user_id) < @pending_limit,
      do: :ok,
      else: {:error, :too_many}
  end
end
