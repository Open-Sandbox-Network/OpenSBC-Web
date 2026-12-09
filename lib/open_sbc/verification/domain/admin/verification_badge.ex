defmodule OpenSbc.Verification.Domain.Admin.VerificationBadge do
  @moduledoc false

  @spec shown?(String.t(), String.t() | nil, String.t() | nil) :: boolean()
  def shown?("verified", domain, website_url) when is_binary(domain) and is_binary(website_url) do
    case URI.new(website_url) do
      {:ok, %URI{host: host}} when is_binary(host) ->
        String.downcase(host) == String.downcase(domain)

      _other ->
        false
    end
  end

  def shown?(_status, _domain, _website_url), do: false
end
