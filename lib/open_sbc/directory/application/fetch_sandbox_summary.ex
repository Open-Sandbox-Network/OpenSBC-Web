defmodule OpenSbc.Directory.Application.FetchSandboxSummary do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.SandboxReader
  alias OpenSbc.Directory.Domain.SandboxSummary

  @spec call(String.t() | pos_integer(), Viewer.t() | nil) ::
          {:ok, SandboxSummary.t()} | {:error, :not_found}
  def call(slug_or_id, viewer) do
    with {:ok, summary} <- read(slug_or_id),
         staff? = Viewer.staff?(viewer),
         viewer_id = viewer && viewer.id,
         true <- SandboxSummary.visible_to?(summary, staff?, viewer_id) || {:error, :not_found} do
      {:ok,
       %{
         summary
         | viewer_is_staff: staff?,
           viewer_owns: viewer_id != nil and SandboxSummary.active_owner_id(summary) == viewer_id
       }}
    end
  end

  defp read(id) when is_integer(id), do: SandboxReader.impl().summary_by_id(id)
  defp read(slug) when is_binary(slug), do: SandboxReader.impl().summary_by_slug(slug)
end
