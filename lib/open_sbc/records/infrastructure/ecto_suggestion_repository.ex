defmodule OpenSbc.Records.Infrastructure.EctoSuggestionRepository do
  @moduledoc false

  @behaviour OpenSbc.Records.Application.SuggestionRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Records.Infrastructure.RecordSuggestionRecord
  alias OpenSbc.Repo

  @statuses %{"pending" => :pending, "approved" => :approved, "declined" => :declined}

  @impl true
  def add(suggestion, %DateTime{} = now) do
    Repo.insert!(%RecordSuggestionRecord{
      sandbox_id: suggestion.sandbox_id,
      user_id: suggestion.user_id,
      title: suggestion.title,
      body: suggestion.body,
      occurred_on: suggestion.occurred_on,
      inserted_at: DateTime.truncate(now, :second)
    })

    :ok
  end

  @impl true
  def get(id) when is_integer(id) and id > 0 do
    base() |> where([suggestion: s], s.id == ^id) |> Repo.one() |> then(&(&1 && to_map(&1)))
  end

  def get(id) when is_binary(id) do
    case Integer.parse(id) do
      {parsed, ""} -> get(parsed)
      _invalid -> nil
    end
  end

  def get(_id), do: nil

  @impl true
  def pending do
    base()
    |> where([suggestion: s], s.status == "pending")
    |> order_by([suggestion: s], asc: s.inserted_at, asc: s.id)
    |> Repo.all()
    |> Enum.map(&to_map/1)
  end

  @impl true
  def pending_count_for(sandbox_id, user_id) do
    from(s in RecordSuggestionRecord,
      where: s.sandbox_id == ^sandbox_id and s.user_id == ^user_id and s.status == "pending",
      select: count(s.id)
    )
    |> Repo.one()
  end

  @impl true
  def resolve(id, status, reviewer_id, %DateTime{} = now) do
    from(s in RecordSuggestionRecord, where: s.id == ^id and s.status == "pending")
    |> Repo.update_all(
      set: [
        status: Atom.to_string(status),
        reviewed_by_id: reviewer_id,
        reviewed_at: DateTime.truncate(now, :second)
      ]
    )

    :ok
  end

  defp base do
    from s in RecordSuggestionRecord,
      as: :suggestion,
      join: sandbox in SandboxRecord,
      on: sandbox.id == s.sandbox_id,
      join: u in UserRecord,
      on: u.id == s.user_id,
      select: {s, sandbox.name, sandbox.slug, u.username}
  end

  defp to_map({suggestion, sandbox_name, sandbox_slug, username}) do
    %{
      id: suggestion.id,
      sandbox_id: suggestion.sandbox_id,
      sandbox_name: sandbox_name,
      sandbox_slug: sandbox_slug,
      username: username,
      title: suggestion.title,
      body: suggestion.body,
      occurred_on: suggestion.occurred_on,
      status: Map.fetch!(@statuses, suggestion.status),
      inserted_at: suggestion.inserted_at
    }
  end
end
