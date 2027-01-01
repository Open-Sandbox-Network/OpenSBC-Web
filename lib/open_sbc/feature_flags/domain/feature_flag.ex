defmodule OpenSbc.FeatureFlags.Domain.FeatureFlag do
  @moduledoc false

  @enforce_keys [:key, :enabled]
  defstruct [:key, :enabled, :starts_at, :ends_at, :trial_until, :required_at, :state]

  @type state :: :off | :scheduled | :trial | :on | :required | :payment_required

  def evaluate(attributes, %DateTime{} = now) do
    flag = struct(__MODULE__, attributes)

    %{flag | state: evaluate_state(flag, now)}
  end

  def disabled(key), do: %__MODULE__{key: key, enabled: false, state: :off}

  defp evaluate_state(flag, now) do
    cond do
      at_or_after?(now, flag.required_at) and not before?(now, flag.starts_at) -> :required
      not flag.enabled -> :off
      at_or_after?(now, flag.ends_at) -> :off
      before?(now, flag.starts_at) -> :scheduled
      flag.trial_until && before?(now, flag.trial_until) -> :trial
      flag.trial_until -> :payment_required
      true -> :on
    end
  end

  defp before?(_now, nil), do: false
  defp before?(%DateTime{} = now, %DateTime{} = other), do: DateTime.compare(now, other) == :lt

  defp at_or_after?(_now, nil), do: false

  defp at_or_after?(%DateTime{} = now, %DateTime{} = other),
    do: DateTime.compare(now, other) != :lt
end
