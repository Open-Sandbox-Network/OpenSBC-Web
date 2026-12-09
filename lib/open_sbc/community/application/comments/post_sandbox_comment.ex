defmodule OpenSbc.Community.Application.Comments.PostSandboxComment do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.Comments.CommentRepository
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.{CommentRules, SandboxSummary}
  alias OpenSbc.Protection.Application.{CheckRate, VerifyHuman}

  @rate_bucket "sandbox-comment"
  @rate_limit 5
  @rate_window_seconds 600

  @type attempt :: %{
          body: term(),
          human_token: String.t() | nil,
          remote_ip: String.t() | nil
        }

  @type failure ::
          :not_found
          | :forbidden
          | :rate_limited
          | :human_check_failed
          | :human_check_unavailable
          | {:invalid, [{:body, String.t()}]}

  @spec call(Viewer.t() | nil, String.t(), attempt()) ::
          {:ok, SandboxSummary.t()} | {:error, failure()}
  def call(%Viewer{} = viewer, slug, %{} = attempt) do
    with {:ok, summary} <- FetchSandboxSummary.call(slug, viewer),
         {:ok, body} <- CommentRules.clean_body(Map.get(attempt, :body)),
         :ok <- CheckRate.call(@rate_bucket, viewer.id, @rate_limit, @rate_window_seconds),
         :ok <- verify_human(attempt),
         {:ok, _comment_id} <-
           CommentRepository.impl().insert(%{
             sandbox_id: summary.id,
             user_id: viewer.id,
             body: body
           }) do
      {:ok, summary}
    end
  end

  def call(_viewer, _slug, _attempt), do: {:error, :forbidden}

  defp verify_human(attempt) do
    case VerifyHuman.call(human_token(attempt), Map.get(attempt, :remote_ip)) do
      :ok -> :ok
      {:error, :failed} -> {:error, :human_check_failed}
      {:error, :unavailable} -> {:error, :human_check_unavailable}
    end
  end

  defp human_token(%{human_token: token}) when is_binary(token), do: token
  defp human_token(_attempt), do: nil
end
