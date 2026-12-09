defmodule OpenSbc.Directory.Application.SourceLinkRepository do
  @moduledoc false

  alias OpenSbc.Directory.Domain.SandboxOverview

  @type new_link :: %{
          sandbox_id: pos_integer(),
          url: String.t(),
          host: String.t(),
          forge: String.t(),
          handle: String.t(),
          repo: String.t() | nil,
          label: String.t() | nil,
          added_by_id: pos_integer()
        }

  @callback list(sandbox_id :: pos_integer()) :: [SandboxOverview.source_link()]
  @callback count(sandbox_id :: pos_integer()) :: non_neg_integer()
  @callback insert(new_link()) :: {:ok, pos_integer()} | {:error, :duplicate}
  @callback delete(sandbox_id :: pos_integer(), link_id :: pos_integer()) ::
              :ok | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
