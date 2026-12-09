defmodule OpenSbc.Reviews.Application.Admin.SetReviewFeatured do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Reviews.Application.Admin.AdminReviewRepository
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term(), boolean()) ::
          {:ok, boolean()} | {:error, :forbidden | :not_found}
  def call(viewer, id, featured) when is_boolean(featured) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         :ok <- AdminReviewRepository.impl().set_featured(id, featured) do
      {:ok, featured}
    end
  end
end
