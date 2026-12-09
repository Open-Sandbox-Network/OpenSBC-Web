defmodule OpenSbc.Community.Application.ReactionRepository do
  @moduledoc false

  alias OpenSbc.Community.Domain.Reaction

  @callback tally(update_ids :: [pos_integer()], viewer_id :: pos_integer() | nil) ::
              %{pos_integer() => [Reaction.tally_row()]}
  @callback toggle(update_id :: pos_integer(), user_id :: pos_integer(), reaction :: String.t()) ::
              :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
