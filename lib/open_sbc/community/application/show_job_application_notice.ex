defmodule OpenSbc.Community.Application.ShowJobApplicationNotice do
  @moduledoc false

  alias OpenSbc.Community.Application.JobApplicationNoticeRepository
  alias OpenSbc.FeatureFlags.Application.EvaluateFeatureFlag

  @notice_key "new-ats"

  def visible? do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    JobApplicationNoticeRepository.impl().active?(@notice_key, now)
  end

  def rollout_dates do
    flag = EvaluateFeatureFlag.call("ats_applications")

    %{
      launch_on: if(flag.state == :scheduled, do: date_label(flag.starts_at)),
      retirement_on: date_label(flag.required_at)
    }
  end

  defp date_label(nil), do: nil
  defp date_label(%DateTime{} = value), do: value |> DateTime.to_date() |> Date.to_iso8601()
end
