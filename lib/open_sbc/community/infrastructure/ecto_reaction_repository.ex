defmodule OpenSbc.Community.Infrastructure.EctoReactionRepository do
  @moduledoc false

  @behaviour OpenSbc.Community.Application.ReactionRepository

  import Ecto.Query

  alias OpenSbc.Community.Infrastructure.ReactionRecord
  alias OpenSbc.Repo

  @impl true
  def tally([], _viewer_id), do: %{}

  def tally(update_ids, viewer_id) do
    viewer_id = viewer_id || 0

    from(r in ReactionRecord,
      where: r.update_id in ^update_ids,
      group_by: [r.update_id, r.reaction],
      select:
        {r.update_id,
         %{
           reaction: r.reaction,
           count: count(),
           mine: fragment("max(? = ?)", r.user_id, ^viewer_id)
         }}
    )
    |> Repo.all()
    |> Enum.group_by(
      fn {update_id, _row} -> update_id end,
      fn {_update_id, row} -> %{row | mine: row.mine == 1} end
    )
  end

  @impl true
  def toggle(update_id, user_id, reaction) do
    {removed, _rows} =
      Repo.delete_all(
        from r in ReactionRecord,
          where: r.update_id == ^update_id and r.user_id == ^user_id and r.reaction == ^reaction
      )

    if removed == 0 do
      Repo.insert!(
        %ReactionRecord{update_id: update_id, user_id: user_id, reaction: reaction},
        on_conflict: :nothing
      )
    end

    :ok
  end
end
