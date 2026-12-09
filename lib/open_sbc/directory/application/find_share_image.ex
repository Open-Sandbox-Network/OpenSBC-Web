defmodule OpenSbc.Directory.Application.FindShareImage do
  @moduledoc false

  alias OpenSbc.Directory.Application.{ContentLocator, FetchSandboxSummary}

  @spec call(String.t(), pos_integer()) :: {:ok, String.t() | nil} | {:error, :not_found}
  def call("user", _id), do: {:ok, nil}

  def call(kind, id) when is_integer(id) do
    with {:ok, sandbox_id} <- locate(kind, id),
         {:ok, summary} <- FetchSandboxSummary.call(sandbox_id, nil) do
      {:ok, summary.banner_file || summary.icon_file}
    end
  end

  def call(_kind, _id), do: {:error, :not_found}

  defp locate("sandbox", id), do: {:ok, id}
  defp locate("update", id), do: ContentLocator.impl().sandbox_of_update(id)
  defp locate("job", id), do: ContentLocator.impl().sandbox_of_job(id)
  defp locate(_kind, _id), do: {:error, :not_found}
end
