defmodule OpenSbc.Directory.Domain.SandboxSummary do
  @moduledoc false

  @enforce_keys [:id, :slug, :name]
  defstruct [
    :id,
    :slug,
    :name,
    :description,
    :website_url,
    :website_status,
    :client_status,
    :dimension,
    :access_stage,
    :notice,
    :community_notice,
    :discord_invite,
    :community_url,
    :icon_file,
    :banner_file,
    :average_rating,
    :owner,
    :shut_down_on,
    :shutdown_record_id,
    tags: [],
    published: true,
    locked: false,
    verified: false,
    rating_count: 0,
    review_count: 0,
    counts: %{updates: 0, jobs: 0, technologies: 0, suggestions: 0},
    viewer_owns: false,
    viewer_is_staff: false
  ]

  @type owner :: %{
          user_id: pos_integer(),
          username: String.t(),
          display_name: String.t() | nil,
          active: boolean(),
          publishing_suspended: boolean()
        }

  @type t :: %__MODULE__{
          id: pos_integer(),
          slug: String.t(),
          name: String.t(),
          description: String.t() | nil,
          website_url: String.t() | nil,
          website_status: String.t(),
          client_status: String.t(),
          dimension: String.t(),
          access_stage: String.t(),
          notice: String.t(),
          community_notice: String.t() | nil,
          discord_invite: String.t() | nil,
          community_url: String.t() | nil,
          icon_file: String.t() | nil,
          banner_file: String.t() | nil,
          average_rating: float() | nil,
          owner: owner() | nil,
          tags: [String.t()],
          published: boolean(),
          shut_down_on: Date.t() | nil,
          shutdown_record_id: pos_integer() | nil,
          locked: boolean(),
          verified: boolean(),
          rating_count: non_neg_integer(),
          review_count: non_neg_integer(),
          counts: %{
            updates: non_neg_integer(),
            jobs: non_neg_integer(),
            technologies: non_neg_integer(),
            suggestions: non_neg_integer()
          },
          viewer_owns: boolean(),
          viewer_is_staff: boolean()
        }

  @spec active_owner_id(t()) :: pos_integer() | nil
  def active_owner_id(%__MODULE__{owner: %{active: true, user_id: user_id}}), do: user_id
  def active_owner_id(_summary), do: nil

  @spec can_manage?(t()) :: boolean()
  def can_manage?(%__MODULE__{viewer_owns: owns, viewer_is_staff: staff}), do: owns or staff

  @spec visible_to?(t(), boolean(), pos_integer() | nil) :: boolean()
  def visible_to?(%__MODULE__{published: true}, _staff?, _viewer_id), do: true
  def visible_to?(_summary, true, _viewer_id), do: true

  def visible_to?(summary, false, viewer_id) when is_integer(viewer_id),
    do: active_owner_id(summary) == viewer_id

  def visible_to?(_summary, _staff?, _viewer_id), do: false

  @spec split_tags(String.t() | nil) :: [String.t()]
  def split_tags(nil), do: []

  def split_tags(tags) do
    tags |> String.split(",") |> Enum.map(&String.trim/1) |> Enum.reject(&(&1 == ""))
  end
end
