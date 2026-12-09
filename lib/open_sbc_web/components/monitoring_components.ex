defmodule OpenSbcWeb.MonitoringComponents do
  @moduledoc false

  use OpenSbcWeb, :html

  attr :status, :map, required: true

  def site_status_panel(assigns) do
    ~H"""
    <section class="panel stack stack--tight" aria-labelledby="overview-status">
      <div class="site-status__head">
        <h2 id="overview-status" class="directory-aside-title">Website status</h2>
        <span class={["site-status__state", "site-status__state--#{@status.state}"]}>
          {state_label(@status.state)}
        </span>
      </div>
      <p :if={@status.state != :unknown} class="subtle">
        {since_label(@status)}
      </p>
      <p :if={@status.state == :unknown} class="subtle">Not checked yet.</p>
      <.uptime_strip :if={@status.state != :unknown} strip={@status.strip} />
      <p :if={@status.uptime} class="site-status__uptime">
        <span class="numeric">{percentage(@status.uptime)}</span> uptime over 90 days
      </p>
      <div :if={@status.outages != []} class="stack stack--tight">
        <h3 class="site-status__subtitle">Recent outages</h3>
        <ul class="site-status__outages">
          <li :for={outage <- @status.outages}>
            <.date at={outage.started_at} />
            <span class="subtle">{outage_length(outage)}</span>
          </li>
        </ul>
      </div>
    </section>
    """
  end

  attr :strip, :list, required: true

  def uptime_strip(assigns) do
    ~H"""
    <ol class="uptime-strip" aria-label="Daily uptime, last 90 days">
      <li
        :for={day <- @strip}
        class={["uptime-strip__day", "uptime-strip__day--#{day_tone(day.ratio)}"]}
        title={day_title(day)}
      >
        <span class="visually-hidden">{day_title(day)}</span>
      </li>
    </ol>
    """
  end

  attr :state, :atom, default: nil

  def site_state_marker(assigns) do
    ~H"""
    <span
      :if={@state in [:up, :down]}
      class={["site-marker", "site-marker--#{@state}"]}
      title={marker_label(@state)}
    >
      <span class="visually-hidden">{marker_label(@state)}</span>
    </span>
    """
  end

  def state_label(:up), do: "Up"
  def state_label(:down), do: "Down"
  def state_label(_state), do: "Unknown"

  defp marker_label(:up), do: "Website up"
  defp marker_label(:down), do: "Website down"

  defp since_label(%{state: :down, since: %DateTime{} = since}),
    do: "Down for #{duration(since, DateTime.utc_now())}"

  defp since_label(%{state: :up, since: %DateTime{} = since}),
    do: "Up for #{duration(since, DateTime.utc_now())}"

  defp since_label(_status), do: "Checked every 5 minutes"

  defp outage_length(%{started_at: started, ended_at: nil}),
    do: "ongoing, #{duration(started, DateTime.utc_now())}"

  defp outage_length(%{started_at: started, ended_at: ended}), do: duration(started, ended)

  def percentage(ratio) do
    value = Float.floor(ratio * 100, 2)
    if value == 100.0, do: "100%", else: :erlang.float_to_binary(value, decimals: 2) <> "%"
  end

  defp duration(from, to) do
    minutes = max(div(DateTime.diff(to, from), 60), 0)

    cond do
      minutes < 60 -> plural(max(minutes, 1), "minute")
      minutes < 2_880 -> plural(div(minutes, 60), "hour")
      true -> plural(div(minutes, 1_440), "day")
    end
  end

  defp plural(1, unit), do: "1 #{unit}"
  defp plural(count, unit), do: "#{count} #{unit}s"

  defp day_tone(nil), do: "empty"
  defp day_tone(ratio) when ratio >= 0.99, do: "up"
  defp day_tone(ratio) when ratio >= 0.95, do: "partial"
  defp day_tone(_ratio), do: "down"

  defp day_title(%{day: day, ratio: nil}), do: "#{format_date(day)}: no checks"
  defp day_title(%{day: day, ratio: ratio}), do: "#{format_date(day)}: #{percentage(ratio)} up"
end
