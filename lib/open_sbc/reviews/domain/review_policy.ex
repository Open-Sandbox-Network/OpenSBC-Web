defmodule OpenSbc.Reviews.Domain.ReviewPolicy do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Reviews.Domain.Review

  @spec can_vote?(Review.t(), pos_integer() | nil) :: boolean()
  def can_vote?(%Review{user_id: author_id} = review, viewer_id) when is_integer(viewer_id),
    do: Review.written?(review) and author_id != viewer_id

  def can_vote?(_review, _viewer_id), do: false

  @spec can_respond?(SandboxSummary.t(), pos_integer() | nil) :: boolean()
  def can_respond?(
        %SandboxSummary{owner: %{user_id: owner_id, active: true, publishing_suspended: false}},
        viewer_id
      )
      when is_integer(viewer_id),
      do: owner_id == viewer_id

  def can_respond?(_sandbox, _viewer_id), do: false

  @spec can_feature?(Viewer.t() | nil) :: boolean()
  def can_feature?(viewer), do: Viewer.staff?(viewer)
end
