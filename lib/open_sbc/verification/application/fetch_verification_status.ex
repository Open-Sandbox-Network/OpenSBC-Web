defmodule OpenSbc.Verification.Application.FetchVerificationStatus do
  @moduledoc false

  alias OpenSbc.Verification.Application.VerificationRepository
  alias OpenSbc.Verification.Domain.{Host, Verification}

  @type status :: %{verification: Verification.t(), badge: boolean()} | nil

  @spec call(pos_integer(), String.t() | nil) :: status()
  def call(sandbox_id, website_url) do
    case VerificationRepository.impl().fetch(sandbox_id) do
      {:ok, verification} ->
        %{verification: verification, badge: Verification.badge?(verification, host(website_url))}

      {:error, :not_found} ->
        nil
    end
  end

  defp host(website_url) do
    case Host.from_website_url(website_url) do
      {:ok, host} -> host
      :error -> nil
    end
  end
end
