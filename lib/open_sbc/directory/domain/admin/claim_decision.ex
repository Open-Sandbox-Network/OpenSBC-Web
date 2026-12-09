defmodule OpenSbc.Directory.Domain.Admin.ClaimDecision do
  @moduledoc false

  @statuses ["pending", "approved", "rejected", "all"]
  @not_pending "This claim has already been decided."

  @type refusal :: {:error, {:invalid, [{:base, String.t()}]}}

  @spec statuses() :: [String.t()]
  def statuses, do: @statuses

  @spec status_options() :: [{String.t(), String.t()}]
  def status_options do
    [{"pending", "Pending"}, {"approved", "Approved"}, {"rejected", "Rejected"}, {"all", "All"}]
  end

  @spec approvable(String.t(), boolean(), non_neg_integer()) :: :ok | refusal()
  def approvable("pending", false, remaining) when remaining > 0, do: :ok

  def approvable("pending", true, _remaining),
    do: refuse("This sandbox already has an owner. Reject the claim instead.")

  def approvable("pending", false, _remaining) do
    refuse(
      "This person has reached their sandbox limit. Raise the limit on their account page first."
    )
  end

  def approvable(_status, _has_owner, _remaining), do: refuse(@not_pending)

  @spec rejectable(String.t()) :: :ok | refusal()
  def rejectable("pending"), do: :ok
  def rejectable(_status), do: refuse(@not_pending)

  defp refuse(message), do: {:error, {:invalid, [base: message]}}
end
