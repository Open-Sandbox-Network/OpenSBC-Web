defmodule OpenSbc.Monitoring.Domain.Probe do
  @moduledoc false

  @maintenance_phrase ~r/\b(under maintenance|down for maintenance|maintenance mode|scheduled maintenance|undergoing maintenance|maintenance in progress|(currently|temporarily) (in|under|down for) maintenance)\b/iu
  @maintenance_word ~r/\bmaintenance\b/iu
  @short_page_characters 1_500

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
          {:ok, %{status: pos_integer(), response_ms: non_neg_integer(), maintenance: boolean()}}
          | {:error, failure()}

  @spec maintenance?(String.t(), String.t()) :: boolean()
  def maintenance?(title, text) do
    Regex.match?(@maintenance_phrase, title <> "\n" <> text) or
      Regex.match?(@maintenance_word, title) or
      (String.length(text) <= @short_page_characters and Regex.match?(@maintenance_word, text))
  end

  @spec outcome(result()) :: :up | :down
  def outcome({:ok, %{maintenance: true}}), do: :down
  def outcome({:ok, %{status: status}}) when status < 500, do: :up
  def outcome(_result), do: :down

  @spec failure_label(result()) :: String.t() | nil
  def failure_label({:ok, %{maintenance: true}}), do: "maintenance"
  def failure_label({:ok, %{status: status}}) when status >= 500, do: "HTTP #{status}"
  def failure_label({:ok, _response}), do: nil
  def failure_label({:error, failure}), do: Atom.to_string(failure)
end
