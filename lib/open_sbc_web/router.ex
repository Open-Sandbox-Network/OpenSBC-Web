defmodule OpenSbcWeb.Router do
  use OpenSbcWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug OpenSbcWeb.Plugs.PromotionTrackingVisitor
    plug :fetch_flash
    plug :protect_from_forgery
    plug OpenSbcWeb.Plugs.SecurityHeaders
    plug OpenSbcWeb.Plugs.PageContext
    plug OpenSbcWeb.Plugs.Viewer, :fetch
    plug OpenSbcWeb.Plugs.CaptureSupportDiagnostics
    plug OpenSbcWeb.Plugs.SiteBanner
    plug :put_root_layout, html: {OpenSbcWeb.Layouts, :root}
  end

  pipeline :live_page do
    plug :put_live_script
  end

  pipeline :passkey_api do
    plug :accepts, ["json"]
    plug :fetch_session
    plug :fetch_flash
    plug :protect_from_forgery
    plug OpenSbcWeb.Plugs.Viewer, :fetch
  end

  pipeline :embed do
    plug :accepts, ["html"]
    plug OpenSbcWeb.Plugs.PageContext
  end

  pipeline :feed do
    plug :accepts, ["xml", "rss"]
  end

  pipeline :stripe_webhook do
    plug :accepts, ["json"]
  end

  pipeline :signed_in do
    plug OpenSbcWeb.Plugs.Viewer, :require_signed_in
  end

  pipeline :signed_out do
    plug OpenSbcWeb.Plugs.Viewer, :require_signed_out
  end

  pipeline :staff do
    plug OpenSbcWeb.Plugs.Viewer, :require_staff
  end

  scope "/", OpenSbcWeb do
    get "/health", HealthController, :show
  end

  scope "/", OpenSbcWeb do
    pipe_through :feed

    get "/updates.xml", FeedController, :updates
    get "/records.xml", FeedController, :records
    get "/sitemap.xml", FeedController, :sitemap
  end

  scope "/", OpenSbcWeb do
    pipe_through :stripe_webhook

    post "/stripe/webhook", StripeWebhookController, :create
  end

  scope "/", OpenSbcWeb do
    pipe_through :browser

    get "/advertising/:id/view", PromotionTrackingController, :view
    get "/advertising/:id/click", PromotionTrackingController, :click
  end

  scope "/embed", OpenSbcWeb do
    pipe_through :embed

    get "/reviews/:sandbox_id", EmbedController, :reviews
  end

  scope "/embed", OpenSbcWeb do
    get "/status/:sandbox_id", EmbedController, :status
  end

  scope "/records", OpenSbcWeb do
    get "/key.json", RecordController, :key
    get "/chains/:slug", RecordController, :chain
  end

  scope "/", OpenSbcWeb do
    pipe_through [:browser, :live_page]

    live_session :public, on_mount: [{OpenSbcWeb.Plugs.Viewer, :default}] do
      live "/index", DirectoryLive, :index
    end
  end

  scope "/", OpenSbcWeb do
    pipe_through [:browser, :signed_in]

    get "/sandboxes/:slug/updates/new", UpdateController, :new
    get "/sandboxes/:slug/advertising", AdvertisingController, :index
    post "/sandboxes/:slug/advertising", AdvertisingController, :create
    post "/sandboxes/:slug/advertising/top-up", AdvertisingController, :top_up
    delete "/sandboxes/:slug/advertising/:id", AdvertisingController, :pause
    get "/support/tickets/new", SupportController, :new
    get "/support/queue", SupportController, :staff_queue
    get "/support/tickets/:id/account", SupportController, :account
    post "/support/tickets/:id/account-consent", SupportController, :account_consent
    post "/support/tickets", SupportController, :create
    post "/support/tickets/:id/replies", SupportController, :reply
    post "/support/diagnostics", SupportController, :diagnostics_consent
  end

  scope "/", OpenSbcWeb do
    pipe_through :browser

    get "/", PageController, :home
    get "/platform", PageController, :platform
    get "/community", PageController, :community
    get "/terms", PageController, :terms
    get "/privacy", PageController, :privacy
    get "/support", SupportController, :index
    get "/support/tickets/:id", SupportController, :show
    post "/theme", ThemeController, :update

    get "/index/leaderboard", LeaderboardController, :index

    get "/records", RecordController, :index
    get "/records/:id", RecordController, :show

    get "/news", NewsController, :index
    get "/news/:slug", NewsController, :show

    get "/sandboxes/:slug", SandboxController, :show
    get "/sandboxes/:slug/reviews", ReviewController, :index
    get "/sandboxes/:slug/updates", UpdateController, :index
    get "/sandboxes/:slug/updates/:id", UpdateController, :show
    get "/sandboxes/:slug/jobs", JobController, :sandbox_index
    get "/sandboxes/:slug/technologies", SandboxTechnologyController, :index
    get "/sandboxes/:slug/records", SandboxRecordController, :index
    get "/sandboxes/:slug/policies", SandboxPolicyController, :index
    get "/sandboxes/:slug/policies/:kind/compare", SandboxPolicyController, :compare
    get "/sandboxes/:slug/suggestions", SuggestionController, :index

    get "/technologies", TechnologyController, :index
    get "/technologies/:slug", TechnologyController, :show
    get "/jobs", JobController, :index
    get "/jobs/:id", JobController, :show
    get "/jobs/:id/applications", JobController, :applications
    post "/jobs/:id/applications", JobController, :submit_application
    get "/job-applications/confirm/:token", JobController, :confirm_application
    put "/jobs/:id/applications/:application_id", JobController, :update_application
    get "/people", PeopleController, :index
    get "/users/:username", ProfileController, :show

    get "/sandbox/:id", LegacyRedirectController, :sandbox
    get "/sandbox/:id/*rest", LegacyRedirectController, :sandbox
    get "/og/:kind/:file", LegacyRedirectController, :og_image
    get "/login", LegacyRedirectController, :to_sign_in
    get "/login/verify", LegacyRedirectController, :to_sign_in
    get "/signup", LegacyRedirectController, :to_sign_up
    get "/forgot-password", LegacyRedirectController, :to_password_forgot
    get "/reset-password", LegacyRedirectController, :to_password_reset
    get "/verify-email", LegacyRedirectController, :to_email_confirmation
    get "/users", LegacyRedirectController, :to_people
    get "/request", LegacyRedirectController, :to_community
    get "/admin/entries", LegacyRedirectController, :to_admin_sandboxes
    get "/admin/access", LegacyRedirectController, :to_admin_sandboxes
    get "/admin/banner", LegacyRedirectController, :to_admin_banners
    get "/admin/user-listings/:id", LegacyRedirectController, :to_admin_user
  end

  scope "/", OpenSbcWeb do
    pipe_through [:browser, :signed_out]

    get "/sign-in", SessionController, :new
    post "/sign-in", SessionController, :create
    get "/sign-in/verify", SessionController, :verify_form
    post "/sign-in/verify", SessionController, :verify
    get "/sign-up", RegistrationController, :new
    post "/sign-up", RegistrationController, :create
    get "/password/forgot", PasswordResetController, :new
    post "/password/forgot", PasswordResetController, :create
    get "/password/reset/:token", PasswordResetController, :edit
    put "/password/reset/:token", PasswordResetController, :update
  end

  scope "/", OpenSbcWeb do
    pipe_through [:passkey_api]

    post "/sign-in/passkey/options", PasskeySessionController, :options
    post "/sign-in/passkey", PasskeySessionController, :create
  end

  scope "/", OpenSbcWeb do
    pipe_through [:passkey_api, :signed_in]

    post "/settings/passkeys/options", PasskeyController, :options
    post "/settings/passkeys", PasskeyController, :create
    post "/records/sign/:token/passkey/options", RecordSignController, :passkey_options
    post "/records/sign/:token/passkey", RecordSignController, :sign_with_passkey
  end

  scope "/", OpenSbcWeb do
    pipe_through :browser

    get "/email/confirm/:token", EmailConfirmationController, :confirm
  end

  scope "/", OpenSbcWeb do
    pipe_through [:browser, :signed_in]

    delete "/sign-out", SessionController, :delete

    get "/settings", SettingsController, :index
    get "/settings/profile", ProfileSettingsController, :edit
    put "/settings/profile", ProfileSettingsController, :update
    get "/settings/sandboxes", SandboxProfilesController, :edit
    put "/settings/sandboxes", SandboxProfilesController, :update
    get "/settings/security", SecurityController, :show
    post "/settings/email", SecurityController, :request_email
    put "/settings/password", SecurityController, :update_password
    get "/settings/two-factor", TwoFactorController, :new
    post "/settings/two-factor", TwoFactorController, :create
    post "/settings/two-factor/confirm", TwoFactorController, :confirm
    delete "/settings/two-factor", TwoFactorController, :delete
    post "/settings/recovery-codes", TwoFactorController, :regenerate_codes
    delete "/settings/passkeys/:id", PasskeyController, :delete
    get "/settings/connections", ConnectionsController, :show
    post "/settings/connections/discord", ConnectionsController, :start_discord
    get "/settings/connections/discord/callback", ConnectionsController, :discord_callback
    delete "/settings/connections/discord", ConnectionsController, :unlink_discord
    post "/settings/source-links", UserSourceLinkController, :create
    delete "/settings/source-links/:id", UserSourceLinkController, :delete
    get "/settings/account/delete", AccountDeletionController, :new
    delete "/settings/account", AccountDeletionController, :delete

    post "/users/:username/vouch", VouchController, :create
    delete "/users/:username/vouch", VouchController, :delete

    post "/sandboxes/:slug/comments", CommentController, :create
    delete "/sandboxes/:slug/comments/:id", CommentController, :delete
    put "/sandboxes/:slug/review", ReviewController, :save
    delete "/sandboxes/:slug/review", ReviewController, :delete
    post "/reviews/:id/vote", ReviewVoteController, :create
    delete "/reviews/:id/vote", ReviewVoteController, :delete
    put "/reviews/:id/response", OwnerResponseController, :save
    delete "/reviews/:id/response", OwnerResponseController, :delete
    post "/sandboxes/:slug/suggestions", SuggestionController, :create
    post "/suggestions/:id/vote", SuggestionVoteController, :create
    delete "/suggestions/:id/vote", SuggestionVoteController, :delete
    post "/sandboxes/:slug/claims", ClaimController, :create

    post "/sandboxes/:slug/updates", UpdateController, :create
    get "/sandboxes/:slug/updates/:id/edit", UpdateController, :edit
    put "/sandboxes/:slug/updates/:id", UpdateController, :update
    delete "/sandboxes/:slug/updates/:id", UpdateController, :delete
    post "/updates/:id/reactions", UpdateReactionController, :toggle
    post "/updates/:id/comments", UpdateCommentController, :create
    delete "/updates/:id/comments/:comment_id", UpdateCommentController, :delete

    get "/sandboxes/:slug/jobs/new", JobController, :new
    post "/sandboxes/:slug/jobs", JobController, :create
    get "/jobs/:id/edit", JobController, :edit
    put "/jobs/:id", JobController, :update
    put "/jobs/:id/status", JobController, :update_status
    delete "/jobs/:id", JobController, :delete

    post "/sandboxes/:slug/technologies", SandboxTechnologyController, :create
    delete "/sandboxes/:slug/technologies/:id", SandboxTechnologyController, :delete
    post "/sandboxes/:slug/technologies/import", SandboxTechnologyController, :import
    put "/sandboxes/:slug/category-labels", SandboxTechnologyController, :label
    post "/sandboxes/:slug/technology-suggestions", TechnologySuggestionController, :create
    post "/technology-suggestions/:id/vote", TechnologySuggestionController, :vote
    delete "/technology-suggestions/:id/vote", TechnologySuggestionController, :unvote

    post "/sandboxes/:slug/source-links", SandboxSourceLinkController, :create
    delete "/sandboxes/:slug/source-links/:id", SandboxSourceLinkController, :delete

    get "/manage", ManageController, :index
    get "/manage/new", ListingController, :new
    post "/manage", ListingController, :create
    get "/manage/:slug", ManageController, :show
    get "/manage/:slug/edit", ListingController, :edit
    put "/manage/:slug", ListingController, :update
    post "/manage/:slug/screenshots", ListingController, :add_screenshot
    delete "/manage/:slug/screenshots/:id", ListingController, :remove_screenshot
    put "/manage/:slug/monitoring", ManageController, :update_monitoring
    put "/manage/:slug/policies/:kind", ManageController, :update_policy
    post "/manage/:slug/monitoring/acknowledge", ManageController, :acknowledge_outage
    get "/manage/:slug/verification", VerificationController, :show
    post "/manage/:slug/verification/check", VerificationController, :check

    get "/manage/:slug/records/new", RecordDraftController, :new
    post "/manage/:slug/records", RecordDraftController, :create
    post "/sandboxes/:slug/record-suggestions", RecordSuggestionController, :create
    post "/manage/:slug/transfers", RecordTransferController, :create
    get "/manage/:slug/delete", ListingDeletionController, :new
    post "/manage/:slug/delete", ListingDeletionController, :create
    post "/transfers/:id/accept", RecordTransferController, :accept
    delete "/transfers/:id", RecordTransferController, :close
    get "/records/sign/:token", RecordSignController, :show
    post "/records/sign/:token", RecordSignController, :sign_with_code
  end

  scope "/admin", OpenSbcWeb.Admin, as: :admin do
    pipe_through [:browser, :staff]

    get "/", DashboardController, :index

    get "/sandboxes", SandboxController, :index
    get "/sandboxes/new", SandboxController, :new
    post "/sandboxes", SandboxController, :create
    get "/sandboxes/:id/edit", SandboxController, :edit
    put "/sandboxes/:id", SandboxController, :update
    delete "/sandboxes/:id", SandboxController, :delete
    put "/sandboxes/:id/owner", SandboxController, :assign_owner
    delete "/sandboxes/:id/owner", SandboxController, :remove_owner
    put "/sandboxes/:id/owner/suspension", SandboxController, :toggle_suspension
    delete "/sandboxes/:id/screenshots/:screenshot_id", SandboxController, :delete_screenshot

    get "/users", UserController, :index
    get "/users/:id", UserController, :show
    put "/users/:id", UserController, :update
    get "/users/:id/delete", UserController, :confirm_delete
    delete "/users/:id", UserController, :delete
    get "/users/:id/restore", AccountRestorationController, :show
    put "/users/:id/restore/email", AccountRestorationController, :update_email
    post "/users/:id/restore/password-link", AccountRestorationController, :create_password_link

    delete "/users/:id/restore/sign-in-checks",
           AccountRestorationController,
           :remove_sign_in_checks

    get "/claims", ClaimController, :index
    put "/claims/:id", ClaimController, :decide
    get "/suggestions", SuggestionController, :index
    put "/suggestions/:id", SuggestionController, :decide
    get "/record-suggestions", RecordSuggestionController, :index
    post "/record-suggestions/:id/approve", RecordSuggestionController, :approve
    delete "/record-suggestions/:id", RecordSuggestionController, :decline
    get "/verifications", VerificationController, :index
    delete "/verifications/:sandbox_id", VerificationController, :revoke

    get "/technologies", TechnologyController, :index
    post "/technologies", TechnologyController, :create
    get "/technologies/:id/edit", TechnologyController, :edit
    put "/technologies/:id", TechnologyController, :update
    delete "/technologies/:id", TechnologyController, :delete
    get "/technology-suggestions", TechnologySuggestionController, :index
    put "/technology-suggestions/:id", TechnologySuggestionController, :decide

    get "/banners", BannerController, :index
    post "/banners", BannerController, :create
    put "/banners/:id", BannerController, :update
    delete "/banners/:id", BannerController, :delete
    get "/support", OpenSbcWeb.SupportController, :staff_queue, alias: false
    put "/support/:id", OpenSbcWeb.SupportController, :status, alias: false
    get "/feature-flags", FeatureFlagController, :index
    post "/feature-flags", FeatureFlagController, :create
    put "/feature-flags/:id", FeatureFlagController, :update
    get "/rollout", RolloutController, :index
    put "/rollout", RolloutController, :update
    get "/promotions", PromotionController, :index
    post "/promotions/house", PromotionController, :create_house_ad
    put "/promotions/house/:id", PromotionController, :update_house_ad
    put "/promotions/campaigns/:id", PromotionController, :suspend

    get "/owner-content", OwnerContentController, :index
    put "/reviews/:id/featured", ReviewController, :toggle_featured
    delete "/reviews/:id", ReviewController, :delete
  end

  if Application.compile_env(:open_sbc, :dev_routes) do
    scope "/dev" do
      pipe_through :browser

      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end

  defp put_live_script(conn, _options), do: assign(conn, :scripts, ["live"])
end
