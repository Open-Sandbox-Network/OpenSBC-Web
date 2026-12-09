defmodule OpenSbc.Verification.Application.RecheckDueVerifications do
  @moduledoc false

  alias OpenSbc.Verification.Application.{VerificationRepository, VerifyDomain}
  alias OpenSbc.Verification.Domain.Host

  @batch_size 50
  @recheck_after_seconds 86_400

  @spec call(DateTime.t()) ::
          {:ok, %{checked: non_neg_integer(), failed: non_neg_integer()}}
  def call(%DateTime{} = now) do
    checked_before = DateTime.add(now, -@recheck_after_seconds, :second)

    due = VerificationRepository.impl().due_for_recheck(checked_before, @batch_size)

    failed =
      Enum.count(due, fn {verification, website_url} ->
        recheck(verification, website_url, now) == :failed
      end)

    {:ok, %{checked: length(due), failed: failed}}
  end

  defp recheck(verification, website_url, now) do
    case Host.from_website_url(website_url) do
      {:ok, host} when host == verification.domain ->
        {:ok, _result} = VerifyDomain.call(verification, host, now)
        :ok

      _changed ->
        VerificationRepository.impl().touch(verification.sandbox_id, now)
    end
  rescue
    _exception -> :failed
  end
end
