defmodule OpenSbc.Reviews.Application.SaveReview do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Protection.Application.CheckRate
  alias OpenSbc.Reviews.Application.ReviewRepository
  alias OpenSbc.Reviews.Domain.ReviewInput

  @saves_per_window 10
  @window_seconds 3600

  @spec call(String.t(), Viewer.t() | nil, map()) ::
          {:ok, SandboxSummary.t()}
          | {:error, :not_found | :forbidden | :rate_limited | {:invalid, [{atom(), String.t()}]}}
  def call(slug, %Viewer{} = viewer, params) when is_map(params) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         {:ok, input} <- ReviewInput.validate(params),
         :ok <- CheckRate.call("review_save", viewer.id, @saves_per_window, @window_seconds) do
      :ok = ReviewRepository.impl().save(sandbox.id, viewer.id, input, now())
      {:ok, sandbox}
    end
  end

  def call(_slug, _viewer, _params), do: {:error, :forbidden}

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
