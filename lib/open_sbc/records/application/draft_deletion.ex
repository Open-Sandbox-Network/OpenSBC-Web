defmodule OpenSbc.Records.Application.DraftDeletion do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.Listings.ListingDeletion
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Records.Application.{DraftRepository, ListOpenTransfers}
  alias OpenSbc.Records.Domain.Draft

  @type view :: %{sandbox: SandboxSummary.t(), refusal: String.t() | nil}

  @spec prepare(Viewer.t() | nil, String.t(), DateTime.t()) ::
          {:ok, view()} | {:error, :not_found | :forbidden}
  def prepare(%Viewer{} = viewer, slug, %DateTime{} = now) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         :ok <- ListingDeletion.authorize(sandbox) do
      {:ok, %{sandbox: sandbox, refusal: refusal(sandbox, now)}}
    end
  end

  def prepare(nil, _slug, _now), do: {:error, :forbidden}

  @spec call(Viewer.t() | nil, String.t(), map(), DateTime.t()) ::
          {:ok, String.t()}
          | {:error, :not_found | :forbidden | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, slug, params, %DateTime{} = now) when is_map(params) do
    with {:ok, %{sandbox: sandbox, refusal: nil}} <- prepare(viewer, slug, now),
         {:ok, input} <- ListingDeletion.validate(params, sandbox.name) do
      {token, draft} = Draft.new(viewer.id, sandbox.id, :delete, %{"reason" => input.reason}, now)
      :ok = DraftRepository.impl().save(draft)
      {:ok, token}
    else
      {:ok, %{refusal: message}} -> {:error, {:invalid, [name: message]}}
      error -> error
    end
  end

  def call(nil, _slug, _params, _now), do: {:error, :forbidden}

  @spec refusal(SandboxSummary.t(), DateTime.t()) :: String.t() | nil
  def refusal(%SandboxSummary{} = sandbox, %DateTime{} = now),
    do: ListingDeletion.refusal(sandbox, ListOpenTransfers.for_sandbox(sandbox.id, now) != nil)
end
