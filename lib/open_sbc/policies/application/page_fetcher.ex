defmodule OpenSbc.Policies.Application.PageFetcher do
  @moduledoc false

  @type failure ::
          atom()
          | {:status, pos_integer()}

  @type page :: %{url: String.t(), body: binary()}

  @callback fetch(url :: String.t(), timeout_ms :: pos_integer()) ::
              {:ok, page()} | {:error, failure()}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
