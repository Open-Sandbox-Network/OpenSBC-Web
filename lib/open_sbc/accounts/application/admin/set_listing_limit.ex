defmodule OpenSbc.Accounts.Application.Admin.SetListingLimit do
  @moduledoc false

  alias OpenSbc.Accounts.Application.Admin.AdminUserRepository
  alias OpenSbc.Accounts.Domain.Admin.{AccountPolicy, ListingLimit}
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term(), term()) ::
          {:ok, %{username: String.t(), limit: non_neg_integer() | nil}}
          | {:error, :forbidden | :not_found | {:invalid, [{:listing_limit, String.t()}]}}
  def call(viewer, id, input) do
    repository = AdminUserRepository.impl()

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, target} <- repository.target(id),
         :ok <- AccountPolicy.allow(AccountPolicy.can_edit_account?(viewer, id, target.role)),
         {:ok, limit} <- ListingLimit.parse(input),
         :ok <- repository.update(id, %{listing_limit: limit}) do
      {:ok, %{username: target.username, limit: limit}}
    end
  end
end
