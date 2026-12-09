defmodule OpenSbc.Monitoring.Infrastructure.SiteMonitorRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key {:sandbox_id, :id, autogenerate: false}

  schema "site_monitors" do
    field :url, :string
    field :state, :string, default: "unknown"
    field :consecutive_failures, :integer, default: 0
    field :pending_failure_at, :utc_datetime
    field :down_since, :utc_datetime
    field :changed_at, :utc_datetime
    field :last_checked_at, :utc_datetime
    field :alerts_enabled, :boolean, default: true
    field :alerts_sent, :integer, default: 0
    field :last_alert_at, :utc_datetime
    field :acknowledged_at, :utc_datetime
  end
end

defmodule OpenSbc.Monitoring.Infrastructure.SiteCheckRecord do
  @moduledoc false

  use Ecto.Schema

  schema "site_checks" do
    field :sandbox_id, :id
    field :checked_at, :utc_datetime
    field :outcome, :string
    field :status, :integer
    field :failure, :string
    field :response_ms, :integer
  end
end

defmodule OpenSbc.Monitoring.Infrastructure.SiteCheckDayRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key false

  schema "site_check_days" do
    field :sandbox_id, :id, primary_key: true
    field :day, :date, primary_key: true
    field :checks, :integer, default: 0
    field :up_checks, :integer, default: 0
  end
end

defmodule OpenSbc.Monitoring.Infrastructure.SiteOutageRecord do
  @moduledoc false

  use Ecto.Schema

  schema "site_outages" do
    field :sandbox_id, :id
    field :started_at, :utc_datetime
    field :ended_at, :utc_datetime
  end
end
