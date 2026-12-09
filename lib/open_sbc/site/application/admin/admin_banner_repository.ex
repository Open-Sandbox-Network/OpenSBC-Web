defmodule OpenSbc.Site.Application.Admin.AdminBannerRepository do
  @moduledoc false

  alias OpenSbc.Site.Domain.Admin.BannerInput

  @type row :: %{
          id: pos_integer(),
          message: String.t(),
          level: String.t(),
          link_url: String.t() | nil,
          link_label: String.t() | nil,
          active: boolean(),
          updated_at: DateTime.t(),
          created_by: String.t() | nil
        }

  @callback recent(limit :: pos_integer()) :: [row()]
  @callback fetch(id :: pos_integer()) :: {:ok, row()} | {:error, :not_found}
  @callback create(BannerInput.attrs(), actor_id :: pos_integer(), activate :: boolean()) ::
              {:ok, pos_integer()}
  @callback update(id :: pos_integer(), BannerInput.attrs()) :: :ok | {:error, :not_found}
  @callback activate(id :: pos_integer()) :: :ok | {:error, :not_found}
  @callback deactivate(id :: pos_integer()) :: :ok | {:error, :not_found}
  @callback delete(id :: pos_integer()) :: :ok | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
