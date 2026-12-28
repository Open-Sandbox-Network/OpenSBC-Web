defmodule OpenSbc.Accounts.Application.IssueLinkToken do
  @moduledoc false

  alias OpenSbc.Accounts.Application.AccountTokenStore
  alias OpenSbc.Accounts.Domain.LinkToken

  @spec call(AccountTokenStore.purpose(), pos_integer(), String.t() | nil, pos_integer()) ::
          String.t()
  def call(purpose, user_id, sent_to, lifetime_minutes) do
    token = LinkToken.from_bytes(:crypto.strong_rand_bytes(LinkToken.random_bytes_needed()))

    expires_at =
      DateTime.utc_now() |> DateTime.add(lifetime_minutes * 60) |> DateTime.truncate(:second)

    :ok =
      AccountTokenStore.impl().issue(
        purpose,
        user_id,
        sent_to,
        LinkToken.digest(token),
        expires_at
      )

    token
  end
end
