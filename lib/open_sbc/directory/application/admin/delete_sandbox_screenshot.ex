defmodule OpenSbc.Directory.Application.Admin.DeleteSandboxScreenshot do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Admin.AdminSandboxRepository
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term(), term()) ::
          {:ok, pos_integer()} | {:error, :forbidden | :not_found}
  def call(viewer, id, screenshot_id) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, screenshot_id} <- Input.id(screenshot_id),
         :ok <- AdminSandboxRepository.impl().delete_screenshot(id, screenshot_id, viewer.id) do
      {:ok, screenshot_id}
    end
  end
end
