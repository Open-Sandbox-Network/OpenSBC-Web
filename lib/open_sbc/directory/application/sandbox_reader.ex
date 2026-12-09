defmodule OpenSbc.Directory.Application.SandboxReader do
  @moduledoc false

  alias OpenSbc.Directory.Domain.SandboxSummary

  @callback summary_by_slug(slug :: String.t()) ::
              {:ok, SandboxSummary.t()} | {:error, :not_found}
  @callback summary_by_id(id :: pos_integer()) :: {:ok, SandboxSummary.t()} | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
