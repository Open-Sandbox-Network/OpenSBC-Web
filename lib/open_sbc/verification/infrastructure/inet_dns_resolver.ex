defmodule OpenSbc.Verification.Infrastructure.InetDnsResolver do
  @moduledoc false

  @behaviour OpenSbc.Verification.Application.DnsResolver

  @query_timeout_ms 2_000
  @retries 2

  @impl true
  def txt_records(host, timeout_ms) do
    with {:ok, records} <- resolve(host, :txt, timeout_ms) do
      {:ok, Enum.map(records, &IO.iodata_to_binary/1)}
    end
  end

  @impl true
  def addresses(host, timeout_ms) do
    ipv4 = Task.async(fn -> resolve(host, :a, timeout_ms) end)
    ipv6 = Task.async(fn -> resolve(host, :aaaa, timeout_ms) end)

    combine(await(ipv4, timeout_ms), await(ipv6, timeout_ms))
  end

  defp combine({:ok, ipv4}, {:ok, ipv6}), do: {:ok, ipv4 ++ ipv6}
  defp combine({:ok, ipv4}, {:error, _failure}), do: {:ok, ipv4}
  defp combine({:error, _failure}, {:ok, ipv6}), do: {:ok, ipv6}
  defp combine({:error, failure}, {:error, _failure}), do: {:error, failure}

  defp await(task, timeout_ms) do
    case Task.yield(task, timeout_ms + 500) || Task.shutdown(task, :brutal_kill) do
      {:ok, result} -> result
      _no_result -> {:error, :timeout}
    end
  end

  defp resolve(host, type, timeout_ms) do
    options = [timeout: min(@query_timeout_ms, timeout_ms), retry: @retries]

    case :inet_res.resolve(String.to_charlist(host), :in, type, options, timeout_ms) do
      {:ok, message} -> {:ok, answers(message, type)}
      {:error, {reason, _message}} -> {:error, failure(reason)}
      {:error, reason} -> {:error, failure(reason)}
    end
  end

  defp answers(message, type) do
    for record <- :inet_dns.msg(message, :anlist),
        :inet_dns.rr(record, :type) == type,
        do: :inet_dns.rr(record, :data)
  end

  defp failure(:nxdomain), do: :nxdomain
  defp failure(:timeout), do: :timeout
  defp failure(_reason), do: :failed
end
