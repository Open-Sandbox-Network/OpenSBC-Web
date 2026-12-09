defmodule OpenSbc.Directory.Application.Admin.AdminSandboxRepository do
  @moduledoc false

  alias OpenSbc.Directory.Domain.Admin.SandboxFilters

  @type list_row :: %{
          id: pos_integer(),
          slug: String.t(),
          name: String.t(),
          website_status: String.t(),
          client_status: String.t(),
          access_stage: String.t(),
          notice: String.t(),
          published: boolean(),
          locked: boolean(),
          icon_file: String.t() | nil,
          owner_username: String.t() | nil
        }

  @type editor :: %{
          sandbox: map(),
          owner: map() | nil,
          screenshots: [map()],
          history: [map()],
          counts: %{atom() => non_neg_integer()}
        }

  @callback list(SandboxFilters.t(), offset :: non_neg_integer(), limit :: pos_integer()) ::
              [list_row()]
  @callback editor(id :: pos_integer()) :: {:ok, editor()} | {:error, :not_found}
  @callback name_taken?(name :: String.t(), except_id :: pos_integer() | nil) :: boolean()
  @callback slug_taken?(slug :: String.t()) :: boolean()
  @callback create(attrs :: map(), actor_id :: pos_integer()) :: {:ok, pos_integer()}
  @callback update(
              id :: pos_integer(),
              changes :: map(),
              fields :: String.t(),
              actor_id :: pos_integer()
            ) :: :ok | {:error, :not_found}
  @callback delete(id :: pos_integer()) :: {:ok, String.t()} | {:error, :not_found}
  @callback assign_owner(
              id :: pos_integer(),
              username :: String.t(),
              actor_id :: pos_integer(),
              now :: DateTime.t()
            ) :: {:ok, String.t()} | {:error, :not_found | :unknown_user}
  @callback remove_owner(id :: pos_integer(), actor_id :: pos_integer()) ::
              :ok | {:error, :not_found | :no_owner}
  @callback toggle_suspension(id :: pos_integer()) ::
              {:ok, boolean()} | {:error, :not_found | :no_owner}
  @callback delete_screenshot(
              id :: pos_integer(),
              screenshot_id :: pos_integer(),
              actor_id :: pos_integer()
            ) :: :ok | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
