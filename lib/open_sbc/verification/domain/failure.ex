defmodule OpenSbc.Verification.Domain.Failure do
  @moduledoc false

  alias OpenSbc.Verification.Domain.Proof

  @max_length 500

  @spec describe(dns_reason :: atom(), file_reason :: atom(), host :: String.t()) :: String.t()
  def describe(dns_reason, file_reason, host) do
    ["DNS record: " <> dns_message(dns_reason, host), "File: " <> file_message(file_reason, host)]
    |> Enum.join("\n")
    |> String.slice(0, @max_length)
  end

  @spec lines(String.t() | nil) :: [String.t()]
  def lines(nil), do: []
  def lines(text), do: String.split(text, "\n", trim: true)

  defp dns_message(:no_record, host),
    do: "No TXT record starting with #{Proof.record_prefix()} was found on #{host}."

  defp dns_message(:record_mismatch, host),
    do: "The TXT record on #{host} does not match your verification code."

  defp dns_message(:dns_timeout, _host), do: "The DNS lookup did not answer in time."
  defp dns_message(reason, host), do: shared_message(reason, host)

  defp file_message(:invalid_manifest, _host), do: "The verification file is not valid JSON."

  defp file_message(:missing_value, _host),
    do: ~s(The verification file has no "verification" value.)

  defp file_message(:value_mismatch, _host),
    do: "The value in the verification file does not match your verification code."

  defp file_message(:private_address, host),
    do: "#{host} points to a private network address."

  defp file_message(:timeout, _host), do: "The website did not answer within 5 seconds."
  defp file_message(:tls, _host), do: "The website does not have a valid HTTPS certificate."

  defp file_message(:too_large, _host),
    do: "The verification file is larger than 16 KB."

  defp file_message(:redirect_elsewhere, host),
    do: "The verification file redirects away from #{host}. Serve it from #{host} itself."

  defp file_message(:not_found, host),
    do: "No verification file was found at #{Proof.manifest_url(host)}."

  defp file_message(:unexpected_response, _host),
    do: "The website did not return the verification file."

  defp file_message(reason, host)
       when reason in [:refused, :closed, :connect_failed, :protocol],
       do: "Could not connect to #{host} over HTTPS."

  defp file_message(reason, host), do: shared_message(reason, host)

  defp shared_message(:not_public_host, _host),
    do: "The website address must use a public domain name."

  defp shared_message(:unresolved, host), do: "The website host #{host} could not be found."
  defp shared_message(_reason, _host), do: "The check could not be completed. Try again later."
end
