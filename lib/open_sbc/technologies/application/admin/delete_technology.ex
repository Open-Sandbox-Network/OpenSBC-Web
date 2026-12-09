defmodule OpenSbc.Technologies.Application.Admin.DeleteTechnology do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.Input
  alias OpenSbc.Technologies.Application.Admin.AdminTechnologyRepository

  @spec call(Viewer.t() | nil, term()) :: {:ok, String.t()} | {:error, :forbidden | :not_found}
  def call(viewer, id) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id) do
      AdminTechnologyRepository.impl().delete(id)
    end
  end
end
