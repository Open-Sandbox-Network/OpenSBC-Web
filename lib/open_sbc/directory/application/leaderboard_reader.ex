defmodule OpenSbc.Directory.Application.LeaderboardReader do
  @moduledoc false

  alias OpenSbc.Directory.Domain.Leaderboard

  @callback rated_sandboxes(minimum_review_length :: non_neg_integer() | nil) ::
              [Leaderboard.rated_sandbox()]

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
