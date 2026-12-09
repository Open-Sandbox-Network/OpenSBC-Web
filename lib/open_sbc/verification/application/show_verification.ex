defmodule OpenSbc.Verification.Application.ShowVerification do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.Listings.ListingAccess
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Verification.Application.VerificationRepository
  alias OpenSbc.Verification.Domain.{Host, Verification}

  @type page :: %{
          sandbox: SandboxSummary.t(),
          state: :ready | :no_website | :private_host,
          host: String.t() | nil,
          verification: Verification.t() | nil,
          badge: boolean()
        }

  @spec call(Viewer.t() | nil, String.t()) :: {:ok, page()} | {:error, :not_found | :forbidden}
  def call(%Viewer{} = viewer, slug) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         :ok <- ListingAccess.authorize_manage(sandbox) do
      {:ok, page(sandbox, Host.from_website_url(sandbox.website_url))}
    end
  end

  def call(nil, _slug), do: {:error, :forbidden}

  defp page(sandbox, :error) do
    %{
      sandbox: sandbox,
      state: :no_website,
      host: nil,
      verification: existing(sandbox),
      badge: false
    }
  end

  defp page(sandbox, {:ok, host}) do
    if Host.public_name?(host) do
      {:ok, verification} = VerificationRepository.impl().ensure(sandbox.id, host)

      %{
        sandbox: sandbox,
        state: :ready,
        host: host,
        verification: verification,
        badge: Verification.badge?(verification, host)
      }
    else
      %{
        sandbox: sandbox,
        state: :private_host,
        host: host,
        verification: existing(sandbox),
        badge: false
      }
    end
  end

  defp existing(sandbox) do
    case VerificationRepository.impl().fetch(sandbox.id) do
      {:ok, verification} -> verification
      {:error, :not_found} -> nil
    end
  end
end
