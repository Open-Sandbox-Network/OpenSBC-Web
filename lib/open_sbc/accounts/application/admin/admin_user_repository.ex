defmodule OpenSbc.Accounts.Application.Admin.AdminUserRepository do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.UserFilters
  alias OpenSbc.Accounts.Domain.Viewer

  @type list_row :: %{
          id: pos_integer(),
          username: String.t(),
          display_name: String.t() | nil,
          role: Viewer.role(),
          initiative_member: boolean(),
          suggestions_banned: boolean(),
          inserted_at: DateTime.t(),
          avatar_file: String.t() | nil,
          owned: non_neg_integer()
        }

  @type detail :: %{
          id: pos_integer(),
          username: String.t(),
          display_name: String.t() | nil,
          role: Viewer.role(),
          initiative_member: boolean(),
          suggestions_banned: boolean(),
          listing_limit: integer() | nil,
          inserted_at: DateTime.t(),
          avatar_file: String.t() | nil,
          sandboxes: [map()],
          claims: [map()]
        }

  @type target :: %{id: pos_integer(), username: String.t(), role: Viewer.role()}

  @type flags :: %{
          optional(:role) => String.t(),
          optional(:initiative_member) => boolean(),
          optional(:suggestions_banned) => boolean(),
          optional(:listing_limit) => non_neg_integer() | nil
        }

  @callback search(
              filters :: UserFilters.t(),
              offset :: non_neg_integer(),
              limit :: pos_integer()
            ) ::
              [list_row()]
  @callback detail(id :: pos_integer()) :: {:ok, detail()} | {:error, :not_found}
  @callback target(id :: pos_integer()) :: {:ok, target()} | {:error, :not_found}
  @callback update(id :: pos_integer(), flags()) :: :ok | {:error, :not_found}
  @callback removal_summary(id :: pos_integer()) :: %{atom() => non_neg_integer()}
  @callback delete(id :: pos_integer()) :: :ok | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
