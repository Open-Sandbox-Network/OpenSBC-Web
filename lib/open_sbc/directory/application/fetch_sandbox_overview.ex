defmodule OpenSbc.Directory.Application.FetchSandboxOverview do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.{OverviewReader, SourceLinkRepository}
  alias OpenSbc.Directory.Domain.{SandboxOverview, SandboxSummary, SourceLinkRules}

  @spec call(SandboxSummary.t(), Viewer.t() | nil) :: {:ok, SandboxOverview.t()}
  def call(%SandboxSummary{} = summary, viewer) do
    reader = OverviewReader.impl()
    owner_id = SandboxSummary.active_owner_id(summary)

    {:ok,
     %SandboxOverview{
       screenshots: reader.screenshots(summary.id),
       source_links: SourceLinkRepository.impl().list(summary.id),
       owner: if(owner_id, do: reader.member_profile(owner_id)),
       can_manage_source_links: SourceLinkRules.can_manage?(summary),
       can_claim: is_struct(viewer, Viewer) and summary.published and is_nil(owner_id)
     }}
  end
end
