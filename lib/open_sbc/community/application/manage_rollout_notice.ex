defmodule OpenSbc.Community.Application.ManageRolloutNotice do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Community.Application.JobApplicationNoticeRepository
  alias OpenSbc.Community.Domain.RolloutNoticeInput

  @notice_key "new-ats"

  def get(viewer) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      JobApplicationNoticeRepository.impl().schedule(@notice_key)
    end
  end

  def update(viewer, params) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, fields} <- RolloutNoticeInput.parse(params) do
      JobApplicationNoticeRepository.impl().update(@notice_key, fields)
    end
  end
end
