defmodule OpenSbc.Profiles.Application.ShowProfile do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer

  alias OpenSbc.Profiles.Application.{
    ProfileRepository,
    UserSourceLinkRepository,
    VouchRepository
  }

  alias OpenSbc.Profiles.Domain.{Profile, SourceLinkEntry}

  @review_limit 10
  @voucher_limit 24

  @type page :: %{
          profile: Profile.t(),
          owned_sandboxes: [ProfileRepository.sandbox()],
          sandbox_entries: [ProfileRepository.sandbox_entry()],
          reviews: [ProfileRepository.review()],
          review_count: non_neg_integer(),
          source_links: [SourceLinkEntry.t()],
          vouch_count: non_neg_integer(),
          vouchers: [VouchRepository.voucher()],
          viewer_vouched: boolean(),
          own_profile: boolean(),
          can_vouch: boolean()
        }

  @spec call(term(), Viewer.t() | nil) :: {:ok, page()} | {:error, :not_found}
  def call(username, viewer) do
    with true <- Profile.plausible_username?(username) || {:error, :not_found},
         {:ok, profile} <- ProfileRepository.impl().profile_by_username(username) do
      {:ok, page(profile, viewer)}
    end
  end

  defp page(profile, viewer) do
    profiles = ProfileRepository.impl()
    vouches = VouchRepository.impl()
    viewer_id = viewer && viewer.id
    own_profile = viewer_id == profile.id
    include_hidden = own_profile or Viewer.staff?(viewer)
    {reviews, review_count} = profiles.written_reviews(profile.id, @review_limit, include_hidden)

    %{
      profile: profile,
      owned_sandboxes: profiles.owned_sandboxes(profile.id, include_hidden),
      sandbox_entries: profiles.sandbox_entries(profile.id, include_hidden),
      reviews: reviews,
      review_count: review_count,
      source_links: UserSourceLinkRepository.impl().list(profile.id),
      vouch_count: vouches.count(profile.id),
      vouchers: vouches.vouchers(profile.id, @voucher_limit),
      viewer_vouched: is_integer(viewer_id) and vouches.exists?(viewer_id, profile.id),
      own_profile: own_profile,
      can_vouch: is_integer(viewer_id) and not own_profile
    }
  end
end
