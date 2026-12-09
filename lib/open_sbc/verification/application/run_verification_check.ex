defmodule OpenSbc.Verification.Application.RunVerificationCheck do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.{FetchSandboxSummary, RecordOwnerActivity}
  alias OpenSbc.Directory.Domain.Listings.ListingAccess
  alias OpenSbc.Protection.Application.CheckRate
  alias OpenSbc.Verification.Application.{VerificationRepository, VerifyDomain}
  alias OpenSbc.Verification.Domain.{Host, Verification}

  @checks_per_window 5
  @window_seconds 900

  @spec call(Viewer.t() | nil, String.t()) ::
          {:ok, %{passed: boolean(), verification: Verification.t()}}
          | {:error, :not_found | :forbidden | :no_website | :private_host | :rate_limited}
  def call(%Viewer{} = viewer, slug) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         :ok <- ListingAccess.authorize_manage(sandbox),
         {:ok, host} <- website_host(sandbox.website_url),
         :ok <-
           CheckRate.call(
             "verify-check",
             "sandbox:#{sandbox.id}",
             @checks_per_window,
             @window_seconds
           ),
         {:ok, verification} <- VerificationRepository.impl().ensure(sandbox.id, host),
         {:ok, result} <- VerifyDomain.call(verification, host, now()) do
      if sandbox.viewer_owns do
        RecordOwnerActivity.call(
          viewer,
          sandbox.id,
          "verification_check",
          "verification",
          nil,
          if(result.passed, do: "passed", else: "failed")
        )
      end

      {:ok, result}
    end
  end

  def call(nil, _slug), do: {:error, :forbidden}

  defp website_host(website_url) do
    case Host.from_website_url(website_url) do
      {:ok, host} -> if Host.public_name?(host), do: {:ok, host}, else: {:error, :private_host}
      :error -> {:error, :no_website}
    end
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
