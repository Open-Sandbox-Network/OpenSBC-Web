defmodule OpenSbc.Verification.Application.VerifyDomain do
  @moduledoc false

  alias OpenSbc.Verification.Application.{DnsResolver, HttpFetcher, VerificationRepository}
  alias OpenSbc.Verification.Domain.{AddressPolicy, Failure, Host, Proof, Verification}

  @budget_ms 5_000
  @task_grace_ms 2_000
  @max_body_bytes 16 * 1024
  @max_redirects 3
  @redirect_statuses [301, 302, 303, 307, 308]

  @spec call(Verification.t(), String.t(), DateTime.t()) ::
          {:ok, %{passed: boolean(), verification: Verification.t()}}
  def call(%Verification{} = verification, host, now) do
    outcome =
      if Host.public_name?(host),
        do: run_checks(host, verification.token),
        else: {:failed, Failure.describe(:not_public_host, :not_public_host, host)}

    updated = Verification.after_check(verification, host, outcome, now)
    :ok = VerificationRepository.impl().save(updated)
    {:ok, %{passed: match?({:passed, _method}, outcome), verification: updated}}
  end

  defp run_checks(host, token) do
    file_task = Task.async(fn -> contained(fn -> check_file(host, token) end) end)
    dns_task = Task.async(fn -> contained(fn -> check_dns(host, token) end) end)
    file_result = await(file_task, :timeout)
    dns_result = await(dns_task, :dns_timeout)

    cond do
      file_result == :ok -> {:passed, :file}
      dns_result == :ok -> {:passed, :dns}
      true -> {:failed, Failure.describe(reason(dns_result), reason(file_result), host)}
    end
  end

  defp await(task, timeout_reason) do
    case Task.yield(task, @budget_ms + @task_grace_ms) || Task.shutdown(task, :brutal_kill) do
      {:ok, result} -> result
      _no_result -> {:error, timeout_reason}
    end
  end

  defp reason({:error, reason}), do: reason

  defp contained(check) do
    check.()
  rescue
    _exception -> {:error, :check_failed}
  catch
    :exit, _reason -> {:error, :check_failed}
  end

  defp check_dns(host, token) do
    case DnsResolver.impl().txt_records(host, @budget_ms) do
      {:ok, records} -> Proof.dns_outcome(records, token)
      {:error, :nxdomain} -> {:error, :unresolved}
      {:error, :timeout} -> {:error, :dns_timeout}
      {:error, _failure} -> {:error, :dns_failed}
    end
  end

  defp check_file(host, token) do
    deadline = System.monotonic_time(:millisecond) + @budget_ms

    with {:ok, addresses} <- resolve(host, deadline),
         {:ok, address} <- public_address(addresses),
         {:ok, body} <- fetch(host, address, Proof.manifest_path(), @max_redirects, deadline) do
      Proof.manifest_outcome(body, token)
    end
  end

  defp resolve(host, deadline) do
    with {:ok, remaining} <- remaining(deadline) do
      case DnsResolver.impl().addresses(host, remaining) do
        {:ok, []} -> {:error, :unresolved}
        {:ok, addresses} -> {:ok, addresses}
        {:error, :timeout} -> {:error, :timeout}
        {:error, _failure} -> {:error, :unresolved}
      end
    end
  end

  defp public_address(addresses) do
    if Enum.all?(addresses, &AddressPolicy.public?/1),
      do: {:ok, AddressPolicy.preferred(addresses)},
      else: {:error, :private_address}
  end

  defp fetch(host, address, path, redirects_left, deadline) do
    with {:ok, remaining} <- remaining(deadline),
         {:ok, response} <-
           HttpFetcher.impl().get(%{
             host: host,
             address: address,
             path: path,
             max_bytes: @max_body_bytes,
             timeout_ms: remaining
           }) do
      follow(response, host, address, redirects_left, deadline)
    end
  end

  defp follow(%{status: 200, body: body}, _host, _address, _redirects_left, _deadline),
    do: {:ok, body}

  defp follow(%{status: 404}, _host, _address, _redirects_left, _deadline),
    do: {:error, :not_found}

  defp follow(%{status: status, location: location}, host, address, redirects_left, deadline)
       when status in @redirect_statuses and redirects_left > 0 do
    case Proof.redirect_path(location, host) do
      {:ok, path} -> fetch(host, address, path, redirects_left - 1, deadline)
      :error -> {:error, :redirect_elsewhere}
    end
  end

  defp follow(%{status: status}, _host, _address, _redirects_left, _deadline)
       when status in @redirect_statuses,
       do: {:error, :redirect_elsewhere}

  defp follow(_response, _host, _address, _redirects_left, _deadline),
    do: {:error, :unexpected_response}

  defp remaining(deadline) do
    case deadline - System.monotonic_time(:millisecond) do
      remaining when remaining > 0 -> {:ok, remaining}
      _expired -> {:error, :timeout}
    end
  end
end
