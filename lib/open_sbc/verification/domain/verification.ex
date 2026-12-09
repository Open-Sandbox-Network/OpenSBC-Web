defmodule OpenSbc.Verification.Domain.Verification do
  @moduledoc false

  @lapse_after_failures 3
  @statuses %{
    "pending" => :pending,
    "verified" => :verified,
    "lapsed" => :lapsed,
    "revoked" => :revoked
  }
  @methods %{"dns" => :dns, "file" => :file}

  @enforce_keys [:sandbox_id, :domain, :token]
  defstruct [
    :sandbox_id,
    :domain,
    :token,
    :method,
    :verified_at,
    :last_checked_at,
    :last_error,
    :revoked_at,
    status: :pending,
    failure_count: 0
  ]

  @type status :: :pending | :verified | :lapsed | :revoked
  @type method :: :dns | :file
  @type outcome :: {:passed, method()} | {:failed, String.t()}

  @type t :: %__MODULE__{
          sandbox_id: pos_integer(),
          domain: String.t(),
          token: String.t(),
          method: method() | nil,
          status: status(),
          verified_at: DateTime.t() | nil,
          last_checked_at: DateTime.t() | nil,
          failure_count: non_neg_integer(),
          last_error: String.t() | nil,
          revoked_at: DateTime.t() | nil
        }

  @spec status_from_string(String.t()) :: status()
  def status_from_string(value), do: Map.get(@statuses, value, :pending)

  @spec method_from_string(String.t() | nil) :: method() | nil
  def method_from_string(value), do: Map.get(@methods, value)

  @spec lapse_after_failures() :: pos_integer()
  def lapse_after_failures, do: @lapse_after_failures

  @spec badge?(t() | nil, String.t() | nil) :: boolean()
  def badge?(%__MODULE__{status: :verified, domain: domain}, host) when is_binary(host),
    do: domain == host

  def badge?(_verification, _host), do: false

  @spec after_check(t(), String.t(), outcome(), DateTime.t()) :: t()
  def after_check(%__MODULE__{} = verification, host, outcome, now) do
    verification
    |> restart_for_new_domain(host)
    |> apply_outcome(outcome, now)
    |> Map.merge(%{domain: host, last_checked_at: now})
  end

  defp restart_for_new_domain(%__MODULE__{domain: host} = verification, host), do: verification

  defp restart_for_new_domain(%__MODULE__{status: :revoked} = verification, _host),
    do: verification

  defp restart_for_new_domain(verification, _host),
    do: %{verification | status: :pending, failure_count: 0, verified_at: nil, method: nil}

  defp apply_outcome(verification, {:passed, method}, now) do
    verified_at =
      if verification.status == :verified, do: verification.verified_at || now, else: now

    %{
      verification
      | status: :verified,
        method: method,
        verified_at: verified_at,
        failure_count: 0,
        last_error: nil
    }
  end

  defp apply_outcome(%__MODULE__{status: :verified} = verification, {:failed, error}, _now) do
    failures = verification.failure_count + 1
    status = if failures >= @lapse_after_failures, do: :lapsed, else: :verified
    %{verification | status: status, failure_count: failures, last_error: error}
  end

  defp apply_outcome(verification, {:failed, error}, _now),
    do: %{verification | last_error: error}
end
