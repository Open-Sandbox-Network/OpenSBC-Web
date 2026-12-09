defmodule OpenSbc.Records.Application.DraftEntry do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.Listings.ListingAccess
  alias OpenSbc.Records.Application.{DraftRepository, RecordRepository}
  alias OpenSbc.Records.Domain.{Draft, EntryRules}

  @spec call(Viewer.t() | nil, String.t(), map(), DateTime.t()) ::
          {:ok, String.t()}
          | {:error, :not_found | :forbidden | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, slug, params, %DateTime{} = now) when is_map(params) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         :ok <- ListingAccess.authorize_manage(sandbox),
         {:ok, input} <-
           EntryRules.validate(
             params,
             %{last_sequence: last_sequence(sandbox.id), shut_down: sandbox.shut_down_on != nil},
             DateTime.to_date(now)
           ) do
      {token, draft} = Draft.new(viewer.id, sandbox.id, :entry, content(input), now)
      :ok = DraftRepository.impl().save(draft)
      {:ok, token}
    end
  end

  def call(nil, _slug, _params, _now), do: {:error, :forbidden}

  @spec last_sequence(pos_integer()) :: pos_integer() | nil
  def last_sequence(sandbox_id) do
    case RecordRepository.impl().head(sandbox_id) do
      nil -> nil
      head -> head.sequence
    end
  end

  defp content(input) do
    %{
      "kind" => Atom.to_string(input.kind),
      "title" => input.title,
      "body" => input.body,
      "occurred_on" => input.occurred_on && Date.to_iso8601(input.occurred_on),
      "corrects" => input.corrects_sequence
    }
  end
end
