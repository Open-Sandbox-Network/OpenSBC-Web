defmodule OpenSbc.Profiles.Application.UserSourceLinkRepository do
  @moduledoc false

  alias OpenSbc.Profiles.Domain.{SourceLink, SourceLinkEntry}

  @callback list(user_id :: pos_integer()) :: [SourceLinkEntry.t()]
  @callback count(user_id :: pos_integer()) :: non_neg_integer()
  @callback listed?(user_id :: pos_integer(), url :: String.t()) :: boolean()
  @callback add(user_id :: pos_integer(), SourceLink.t(), label :: String.t() | nil) ::
              {:ok, SourceLinkEntry.t()} | {:error, :duplicate}
  @callback remove(user_id :: pos_integer(), link_id :: pos_integer()) ::
              :ok | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
