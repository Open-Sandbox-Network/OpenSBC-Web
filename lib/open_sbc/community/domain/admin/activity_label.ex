defmodule OpenSbc.Community.Domain.Admin.ActivityLabel do
  @moduledoc false

  @labels %{
    "create_update" => "Wrote an update",
    "publish_update" => "Published an update",
    "edit_update" => "Edited an update",
    "delete_update" => "Deleted an update",
    "delete_comment" => "Deleted a comment",
    "respond_review" => "Replied to a review",
    "delete_review_response" => "Removed a reply to a review",
    "create_job" => "Posted a job",
    "edit_job" => "Edited a job",
    "reopen_job" => "Reopened a job",
    "pause_job" => "Paused a job",
    "close_job" => "Closed a job",
    "update_job_status" => "Changed the status of a job",
    "delete_job" => "Deleted a job",
    "add_source_link" => "Added a source link",
    "remove_source_link" => "Removed a source link",
    "assign_technology" => "Added a technology",
    "remove_technology" => "Removed a technology",
    "import_technologies" => "Imported technologies",
    "label_category" => "Labelled a technology category",
    "verification_check" => "Checked the website domain"
  }

  @spec text(String.t()) :: String.t()
  def text(action) do
    case Map.fetch(@labels, action) do
      {:ok, label} -> label
      :error -> action |> String.replace("_", " ") |> String.capitalize()
    end
  end
end
