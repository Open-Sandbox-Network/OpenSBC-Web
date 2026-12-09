defmodule OpenSbc.Media.Application.ImageRepository do
  @moduledoc false

  alias OpenSbc.Media.Domain.Image

  @callback insert(Image.t()) :: {:ok, Image.t()} | {:error, term()}
  @callback fetch(id :: String.t()) :: {:ok, Image.t()} | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
