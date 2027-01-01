defmodule OpenSbc.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children =
      [
        OpenSbc.Repo,
        {Ecto.Migrator,
         repos: Application.fetch_env!(:open_sbc, :ecto_repos), skip: skip_migrations?()},
        {Phoenix.PubSub, name: OpenSbc.PubSub},
        OpenSbc.Protection.Infrastructure.EtsRateLimiter
      ] ++ scheduled_work() ++ [OpenSbcWeb.Endpoint]

    Supervisor.start_link(children, strategy: :one_for_one, name: OpenSbc.Supervisor)
  end

  defp scheduled_work do
    if Application.get_env(:open_sbc, :scheduled_work, true),
      do: [
        OpenSbc.Verification.Infrastructure.RecheckScheduler,
        OpenSbc.Monitoring.Infrastructure.MonitorScheduler,
        OpenSbc.Policies.Infrastructure.PolicyScheduler,
        OpenSbc.Support.Infrastructure.DiagnosticPruner,
        OpenSbc.Advertising.Infrastructure.BillingEventPruner,
        OpenSbc.Community.Infrastructure.PendingJobApplicationPruner
      ],
      else: []
  end

  @impl true
  def config_change(changed, _new, removed) do
    OpenSbcWeb.Endpoint.config_change(changed, removed)
    :ok
  end

  defp skip_migrations? do
    System.get_env("RELEASE_NAME") == nil
  end
end
