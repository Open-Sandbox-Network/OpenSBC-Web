defmodule OpenSbc.Reviews.Application.Admin.RemoveReview do
  @moduledoc false

  require Logger

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Reviews.Application.Admin.AdminReviewRepository
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term()) :: {:ok, :removed} | {:error, :forbidden | :not_found}
  def call(viewer, id) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         :ok <- AdminReviewRepository.impl().remove(id) do
      Logger.info("Review #{id} removed by staff member #{viewer.id}.")
      {:ok, :removed}
    end
  end
end
