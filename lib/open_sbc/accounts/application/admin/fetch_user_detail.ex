defmodule OpenSbc.Accounts.Application.Admin.FetchUserDetail do
  @moduledoc false

  alias OpenSbc.Accounts.Application.Admin.AdminUserRepository
  alias OpenSbc.Accounts.Domain.Admin.{AccountPolicy, ListingLimit}
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term()) ::
          {:ok,
           %{
             user: AdminUserRepository.detail(),
             limit: %{
               custom: integer() | nil,
               effective: non_neg_integer(),
               default: pos_integer(),
               owned: non_neg_integer(),
               remaining: non_neg_integer()
             },
             can: %{
               edit: boolean(),
               restore_access: boolean(),
               change_role: boolean(),
               delete: boolean()
             }
           }}
          | {:error, :forbidden | :not_found}
  def call(viewer, id) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, user} <- AdminUserRepository.impl().detail(id) do
      owned = length(user.sandboxes)

      {:ok,
       %{
         user: user,
         limit: %{
           custom: user.listing_limit,
           effective: ListingLimit.effective(user.listing_limit),
           default: ListingLimit.default(),
           owned: owned,
           remaining: ListingLimit.remaining(user.listing_limit, owned)
         },
         can: %{
           edit: AccountPolicy.can_edit_account?(viewer, user.id, user.role),
           restore_access: AccountPolicy.can_restore_access?(viewer, user.role),
           change_role: AccountPolicy.can_change_role?(viewer, user.role),
           delete: AccountPolicy.can_delete?(viewer, user.role)
         }
       }}
    end
  end
end
