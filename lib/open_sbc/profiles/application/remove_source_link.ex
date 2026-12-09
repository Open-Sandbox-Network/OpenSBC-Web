defmodule OpenSbc.Profiles.Application.RemoveSourceLink do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Profiles.Application.UserSourceLinkRepository

  @largest_id 9_223_372_036_854_775_807

  @spec call(Viewer.t(), term()) :: {:ok, pos_integer()} | {:error, :not_found}
  def call(%Viewer{} = viewer, link_id)
      when is_integer(link_id) and link_id > 0 and link_id <= @largest_id do
    case UserSourceLinkRepository.impl().remove(viewer.id, link_id) do
      :ok -> {:ok, link_id}
      {:error, :not_found} -> {:error, :not_found}
    end
  end

  def call(%Viewer{}, _link_id), do: {:error, :not_found}
end
