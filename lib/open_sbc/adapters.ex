defmodule OpenSbc.Adapters do
  @moduledoc false

  @spec of(module()) :: module()
  def of(port), do: :open_sbc |> Application.fetch_env!(:adapters) |> Map.fetch!(port)
end
