defmodule OpenSbc.Site.Application.Admin.CreateBanner do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Application.Admin.AdminBannerRepository
  alias OpenSbc.Site.Domain.Admin.{BannerInput, Input}

  @spec call(Viewer.t() | nil, map()) ::
          {:ok, :shown | :saved}
          | {:error, :forbidden | {:invalid, [{atom(), String.t()}]}}
  def call(viewer, params) when is_map(params) do
    show? = Input.flag(Map.get(params, "publish"))

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, attrs} <- BannerInput.parse(params),
         {:ok, _id} <- AdminBannerRepository.impl().create(attrs, viewer.id, show?) do
      {:ok, if(show?, do: :shown, else: :saved)}
    end
  end
end
