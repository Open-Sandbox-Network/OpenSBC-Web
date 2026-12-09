defmodule OpenSbc.Profiles.Domain.VouchPolicy do
  @moduledoc false

  @minimum_account_age_hours 24
  @daily_limit 10
  @window_seconds 24 * 60 * 60

  @type facts :: %{
          voucher_id: pos_integer(),
          target_id: pos_integer(),
          voucher_joined_at: DateTime.t() | nil,
          given_in_window: non_neg_integer(),
          now: DateTime.t()
        }

  @spec window_start(DateTime.t()) :: DateTime.t()
  def window_start(now), do: DateTime.add(now, -@window_seconds, :second)

  @spec check(facts()) :: :ok | {:error, String.t()}
  def check(%{voucher_id: same, target_id: same}), do: {:error, "You cannot vouch for yourself."}

  def check(facts) do
    cond do
      not old_enough?(facts.voucher_joined_at, facts.now) ->
        {:error, "New accounts can vouch after #{@minimum_account_age_hours} hours."}

      facts.given_in_window >= @daily_limit ->
        {:error, "You can vouch for up to #{@daily_limit} people a day."}

      true ->
        :ok
    end
  end

  defp old_enough?(%DateTime{} = joined_at, now),
    do: DateTime.diff(now, joined_at, :hour) >= @minimum_account_age_hours

  defp old_enough?(nil, _now), do: false
end
