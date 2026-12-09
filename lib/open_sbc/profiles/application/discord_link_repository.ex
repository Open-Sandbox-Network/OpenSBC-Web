defmodule OpenSbc.Profiles.Application.DiscordLinkRepository do
  @moduledoc false

  alias OpenSbc.Profiles.Domain.DiscordIdentity

  @type link :: %{
          discord_username: String.t(),
          discord_global_name: String.t() | nil,
          linked_at: DateTime.t()
        }

  @callback for_user(user_id :: pos_integer()) :: link() | nil
  @callback link(user_id :: pos_integer(), DiscordIdentity.t(), linked_at :: DateTime.t()) ::
              :ok | {:error, :taken}
  @callback unlink(user_id :: pos_integer()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
