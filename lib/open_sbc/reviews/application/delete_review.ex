defmodule OpenSbc.Reviews.Application.DeleteReview do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Reviews.Application.ReviewRepository

  @spec call(String.t(), Viewer.t() | nil) ::
          {:ok, SandboxSummary.t()} | {:error, :not_found | :forbidden}
  def call(slug, %Viewer{} = viewer) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer) do
      :ok = ReviewRepository.impl().delete(sandbox.id, viewer.id)
      {:ok, sandbox}
    end
  end

  def call(_slug, _viewer), do: {:error, :forbidden}
end
