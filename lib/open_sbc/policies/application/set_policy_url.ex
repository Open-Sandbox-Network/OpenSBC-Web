defmodule OpenSbc.Policies.Application.SetPolicyUrl do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.Listings.ListingAccess
  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Policies.Application.{PolicyRepository, ScanSandboxPolicies}
  alias OpenSbc.Policies.Domain.{PolicyKind, PolicySource}

  @spec call(Viewer.t() | nil, String.t(), term(), term(), DateTime.t()) ::
          {:ok, %{slug: String.t(), outcome: ScanSandboxPolicies.outcome() | :cleared}}
          | {:error, :not_found | :forbidden | {:invalid, [{:url, String.t()}]}}
  def call(%Viewer{} = viewer, slug, kind_param, url_param, %DateTime{} = now) do
    repository = PolicyRepository.impl()

    with kind when not is_nil(kind) <- PolicyKind.from_param(kind_param) || {:error, :not_found},
         {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         :ok <- ListingAccess.authorize_manage(sandbox),
         {:ok, url} <- url(url_param) do
      source = repository.source(sandbox.id, kind) || PolicySource.new(sandbox.id, kind)

      case url do
        nil ->
          repository.save_source(%{source | url: nil, manual: false, status: :pending})
          {:ok, %{slug: sandbox.slug, outcome: :cleared}}

        url ->
          repository.save_source(%{source | url: url, manual: true, status: :pending})

          outcomes =
            ScanSandboxPolicies.call(
              %{
                sandbox_id: sandbox.id,
                slug: sandbox.slug,
                website_url: sandbox.website_url || url
              },
              now
            )

          {:ok, %{slug: sandbox.slug, outcome: Map.fetch!(outcomes, kind)}}
      end
    end
  end

  def call(nil, _slug, _kind, _url, _now), do: {:error, :forbidden}

  defp url(value) do
    case Text.line(value) do
      "" ->
        {:ok, nil}

      line ->
        case Text.web_address(line) do
          {:ok, url} -> {:ok, url}
          :error -> {:error, {:invalid, [url: Text.web_address_message()]}}
        end
    end
  end
end
