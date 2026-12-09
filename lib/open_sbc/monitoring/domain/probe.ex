defmodule OpenSbc.Monitoring.Domain.Probe do
  @moduledoc false

  @type failure ::
          :invalid_address
          | :private_address
          | :dns
          | :timeout
          | :tls
          | :refused
          | :closed
          | :connect_failed
          | :protocol

  @type result ::
          {:ok, %{status: pos_integer(), response_ms: non_neg_integer()}} | {:error, failure()}

  @spec outcome(result()) :: :up | :down
  def outcome({:ok, %{status: status}}) when status < 500, do: :up
  def outcome(_result), do: :down

  @spec failure_label(result()) :: String.t() | nil
  def failure_label({:ok, %{status: status}}) when status >= 500, do: "HTTP #{status}"
  def failure_label({:ok, _response}), do: nil
  def failure_label({:error, failure}), do: Atom.to_string(failure)
end
