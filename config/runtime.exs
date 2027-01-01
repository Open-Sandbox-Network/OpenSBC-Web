import Config

if System.get_env("PHX_SERVER") do
  config :open_sbc, OpenSbcWeb.Endpoint, server: true
end

config :open_sbc, OpenSbcWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

config :open_sbc, :community,
  discord_url: "https://discord.gg/7sGB36rGq",
  source_url: "https://git.open-sbc.org/"

config :open_sbc, :public_url, "http://localhost:4000"

development_records_key = "8oKOkdV267uICqBwjNuKwamaU3n8iD55Cf9+06czrsY="

config :open_sbc, :records_signing_key, development_records_key

config :open_sbc, :stripe,
  secret_key: System.get_env("STRIPE_SECRET_KEY"),
  webhook_secret: System.get_env("STRIPE_WEBHOOK_SECRET")

config :open_sbc, :discord,
  client_id: System.get_env("DISCORD_CLIENT_ID"),
  client_secret: System.get_env("DISCORD_CLIENT_SECRET")

config :open_sbc, :adapters, %{
  OpenSbc.Accounts.Application.AccountRepository =>
    OpenSbc.Accounts.Infrastructure.EctoAccountRepository,
  OpenSbc.Accounts.Application.AccountTokenStore =>
    OpenSbc.Accounts.Infrastructure.EctoAccountTokenStore,
  OpenSbc.Accounts.Application.Admin.AdminUserRepository =>
    OpenSbc.Accounts.Infrastructure.Admin.EctoAdminUserRepository,
  OpenSbc.Accounts.Application.AuthEventLog => OpenSbc.Accounts.Infrastructure.EctoAuthEventLog,
  OpenSbc.Accounts.Application.PasskeyRepository =>
    OpenSbc.Accounts.Infrastructure.EctoPasskeyRepository,
  OpenSbc.Accounts.Application.PasskeyVerifier =>
    OpenSbc.Accounts.Infrastructure.WaxPasskeyVerifier,
  OpenSbc.Accounts.Application.PasswordHasher =>
    OpenSbc.Accounts.Infrastructure.Argon2PasswordHasher,
  OpenSbc.Accounts.Application.SessionRevoker =>
    OpenSbc.Accounts.Infrastructure.EctoSessionRevoker,
  OpenSbc.Accounts.Application.SessionStore => OpenSbc.Accounts.Infrastructure.EctoSessionStore,
  OpenSbc.Accounts.Application.TwoFactorRepository =>
    OpenSbc.Accounts.Infrastructure.EctoTwoFactorRepository,
  OpenSbc.FeatureFlags.Application.FeatureFlagRepository =>
    OpenSbc.FeatureFlags.Infrastructure.EctoFeatureFlagRepository,
  OpenSbc.Advertising.Application.CampaignRepository =>
    OpenSbc.Advertising.Infrastructure.EctoCampaignRepository,
  OpenSbc.Advertising.Application.WalletRepository =>
    OpenSbc.Advertising.Infrastructure.EctoAdvertiserWalletRepository,
  OpenSbc.Advertising.Application.HouseAdRepository =>
    OpenSbc.Advertising.Infrastructure.EctoHouseAdRepository,
  OpenSbc.Support.Application.SupportRepository =>
    OpenSbc.Support.Infrastructure.EctoSupportRepository,
  OpenSbc.Community.Application.Admin.AdminContentReader =>
    OpenSbc.Community.Infrastructure.Admin.EctoAdminContentReader,
  OpenSbc.Community.Application.Admin.AdminSuggestionRepository =>
    OpenSbc.Community.Infrastructure.Admin.EctoAdminSuggestionRepository,
  OpenSbc.Community.Application.Comments.CommentRepository =>
    OpenSbc.Community.Infrastructure.Comments.EctoCommentRepository,
  OpenSbc.Community.Application.JobRepository =>
    OpenSbc.Community.Infrastructure.EctoJobRepository,
  OpenSbc.Community.Application.JobApplicationRepository =>
    OpenSbc.Community.Infrastructure.EctoJobApplicationRepository,
  OpenSbc.Community.Application.JobApplicationNoticeRepository =>
    OpenSbc.Community.Infrastructure.EctoJobApplicationNoticeRepository,
  OpenSbc.Community.Application.ReactionRepository =>
    OpenSbc.Community.Infrastructure.EctoReactionRepository,
  OpenSbc.Community.Application.SitemapReader =>
    OpenSbc.Community.Infrastructure.EctoSitemapReader,
  OpenSbc.Community.Application.SuggestionRepository =>
    OpenSbc.Community.Infrastructure.EctoSuggestionRepository,
  OpenSbc.Community.Application.UpdateCommentRepository =>
    OpenSbc.Community.Infrastructure.EctoUpdateCommentRepository,
  OpenSbc.Community.Application.UpdateRepository =>
    OpenSbc.Community.Infrastructure.EctoUpdateRepository,
  OpenSbc.Directory.Application.Admin.AdminClaimRepository =>
    OpenSbc.Directory.Infrastructure.Admin.EctoAdminClaimRepository,
  OpenSbc.Directory.Application.Admin.AdminSandboxRepository =>
    OpenSbc.Directory.Infrastructure.Admin.EctoAdminSandboxRepository,
  OpenSbc.Directory.Application.ContentLocator =>
    OpenSbc.Directory.Infrastructure.EctoContentLocator,
  OpenSbc.Directory.Application.DirectoryReader =>
    OpenSbc.Directory.Infrastructure.EctoDirectoryReader,
  OpenSbc.Directory.Application.HomeReader => OpenSbc.Directory.Infrastructure.EctoHomeReader,
  OpenSbc.Directory.Application.LeaderboardReader =>
    OpenSbc.Directory.Infrastructure.EctoLeaderboardReader,
  OpenSbc.Directory.Application.Listings.ClaimRepository =>
    OpenSbc.Directory.Infrastructure.Listings.EctoClaimRepository,
  OpenSbc.Directory.Application.Listings.ListingRepository =>
    OpenSbc.Directory.Infrastructure.Listings.EctoListingRepository,
  OpenSbc.Directory.Application.OverviewReader =>
    OpenSbc.Directory.Infrastructure.EctoOverviewReader,
  OpenSbc.Directory.Application.OwnerActivityLog =>
    OpenSbc.Directory.Infrastructure.EctoOwnerActivityLog,
  OpenSbc.Directory.Application.SandboxReader =>
    OpenSbc.Directory.Infrastructure.EctoSandboxReader,
  OpenSbc.Directory.Application.SourceLinkRepository =>
    OpenSbc.Directory.Infrastructure.EctoSourceLinkRepository,
  OpenSbc.Mail.Application.MailDelivery => OpenSbc.Mail.Infrastructure.SwooshMailDelivery,
  OpenSbc.Media.Application.ImageProcessor => OpenSbc.Media.Infrastructure.FfmpegImageProcessor,
  OpenSbc.Media.Application.ImageRepository => OpenSbc.Media.Infrastructure.EctoImageRepository,
  OpenSbc.Media.Application.MediaStore => OpenSbc.Media.Infrastructure.FileMediaStore,
  OpenSbc.Profiles.Application.DiscordLinkRepository =>
    OpenSbc.Profiles.Infrastructure.EctoDiscordLinkRepository,
  OpenSbc.Profiles.Application.DiscordOAuth => OpenSbc.Profiles.Infrastructure.ReqDiscordOAuth,
  OpenSbc.Profiles.Application.ProfileRepository =>
    OpenSbc.Profiles.Infrastructure.EctoProfileRepository,
  OpenSbc.Profiles.Application.SandboxProfileRepository =>
    OpenSbc.Profiles.Infrastructure.EctoSandboxProfileRepository,
  OpenSbc.Profiles.Application.UserSourceLinkRepository =>
    OpenSbc.Profiles.Infrastructure.EctoUserSourceLinkRepository,
  OpenSbc.Profiles.Application.VouchRepository =>
    OpenSbc.Profiles.Infrastructure.EctoVouchRepository,
  OpenSbc.Protection.Application.HumanCheck => OpenSbc.Protection.Infrastructure.TurnstileCheck,
  OpenSbc.Protection.Application.RateLimiter => OpenSbc.Protection.Infrastructure.EtsRateLimiter,
  OpenSbc.Reviews.Application.Admin.AdminReviewRepository =>
    OpenSbc.Reviews.Infrastructure.Admin.EctoAdminReviewRepository,
  OpenSbc.Reviews.Application.ReviewReader => OpenSbc.Reviews.Infrastructure.EctoReviewReader,
  OpenSbc.Reviews.Application.ReviewRepository =>
    OpenSbc.Reviews.Infrastructure.EctoReviewRepository,
  OpenSbc.Site.Application.Admin.AdminBannerRepository =>
    OpenSbc.Site.Infrastructure.Admin.EctoAdminBannerRepository,
  OpenSbc.Site.Application.Admin.DashboardCounter =>
    OpenSbc.Site.Infrastructure.Admin.EctoDashboardCounter,
  OpenSbc.Site.Application.BannerRepository => OpenSbc.Site.Infrastructure.EctoBannerRepository,
  OpenSbc.Site.Application.HealthProbe => OpenSbc.Site.Infrastructure.EctoHealthProbe,
  OpenSbc.Site.Application.NewsCatalogue => OpenSbc.Site.Infrastructure.CompiledNewsCatalogue,
  OpenSbc.Technologies.Application.Admin.AdminTechnologyRepository =>
    OpenSbc.Technologies.Infrastructure.Admin.EctoAdminTechnologyRepository,
  OpenSbc.Technologies.Application.Admin.AdminTechnologySuggestionRepository =>
    OpenSbc.Technologies.Infrastructure.Admin.EctoAdminTechnologySuggestionRepository,
  OpenSbc.Technologies.Application.StackRepository =>
    OpenSbc.Technologies.Infrastructure.EctoStackRepository,
  OpenSbc.Technologies.Application.SuggestionRepository =>
    OpenSbc.Technologies.Infrastructure.EctoSuggestionRepository,
  OpenSbc.Technologies.Application.TechnologyCatalogue =>
    OpenSbc.Technologies.Infrastructure.EctoTechnologyCatalogue,
  OpenSbc.Technologies.Application.UsageReader =>
    OpenSbc.Technologies.Infrastructure.EctoUsageReader,
  OpenSbc.Verification.Application.Admin.AdminVerificationRepository =>
    OpenSbc.Verification.Infrastructure.Admin.EctoAdminVerificationRepository,
  OpenSbc.Monitoring.Application.MonitorRepository =>
    OpenSbc.Monitoring.Infrastructure.EctoMonitorRepository,
  OpenSbc.Monitoring.Application.SiteProber => OpenSbc.Monitoring.Infrastructure.MintSiteProber,
  OpenSbc.Records.Application.DraftRepository =>
    OpenSbc.Records.Infrastructure.EctoDraftRepository,
  OpenSbc.Records.Application.SuggestionRepository =>
    OpenSbc.Records.Infrastructure.EctoSuggestionRepository,
  OpenSbc.Policies.Application.PageFetcher => OpenSbc.Policies.Infrastructure.MintPageFetcher,
  OpenSbc.Policies.Application.PolicyRepository =>
    OpenSbc.Policies.Infrastructure.EctoPolicyRepository,
  OpenSbc.Records.Application.SnapshotRepository =>
    OpenSbc.Records.Infrastructure.EctoSnapshotRepository,
  OpenSbc.Directory.Application.Listings.ShutdownRepository =>
    OpenSbc.Directory.Infrastructure.EctoShutdownRepository,
  OpenSbc.Directory.Application.Listings.ListingDeletionRepository =>
    OpenSbc.Directory.Infrastructure.Listings.EctoListingDeletionRepository,
  OpenSbc.Records.Application.TransferRepository =>
    OpenSbc.Records.Infrastructure.EctoTransferRepository,
  OpenSbc.Directory.Application.Listings.OwnershipRepository =>
    OpenSbc.Directory.Infrastructure.EctoOwnershipRepository,
  OpenSbc.Records.Application.RecordRepository =>
    OpenSbc.Records.Infrastructure.EctoRecordRepository,
  OpenSbc.Records.Application.RecordSigner => OpenSbc.Records.Infrastructure.Ed25519RecordSigner,
  OpenSbc.Verification.Application.DnsResolver =>
    OpenSbc.Verification.Infrastructure.InetDnsResolver,
  OpenSbc.Verification.Application.HttpFetcher =>
    OpenSbc.Verification.Infrastructure.MintHttpFetcher,
  OpenSbc.Verification.Application.VerificationRepository =>
    OpenSbc.Verification.Infrastructure.EctoVerificationRepository
}

if config_env() == :dev do
  config :open_sbc, OpenSbcWeb.Endpoint,
    live_reload: [
      web_console_logger: true,
      patterns: [
        ~r"priv/static/(?!uploads/).*\.(js|css|png|jpeg|jpg|gif|svg)$"E,
        ~r"lib/open_sbc_web/router\.ex$"E,
        ~r"lib/open_sbc_web/(controllers|live|components)/.*\.(ex|heex)$"E
      ]
    ]
end

if config_env() in [:dev, :test] do
  config :open_sbc, :turnstile,
    site_key: "1x00000000000000000000AA",
    secret_key: "1x0000000000000000000000000000000AA"
end

if config_env() == :prod do
  required_env = fn name ->
    System.get_env(name) ||
      raise "environment variable #{name} is missing"
  end

  secret_key_base = required_env.("SECRET_KEY_BASE")

  if byte_size(secret_key_base) < 64 do
    raise "environment variable SECRET_KEY_BASE must be at least 64 bytes"
  end

  config :open_sbc, OpenSbc.Repo,
    database: required_env.("DATABASE_PATH"),
    pool_size: String.to_integer(System.get_env("POOL_SIZE", "5")),
    cache_size: -8000

  config :open_sbc, :media_path, required_env.("MEDIA_PATH")

  host = required_env.("PHX_HOST")

  config :open_sbc, :public_url, "https://" <> host

  records_key = required_env.("RECORDS_SIGNING_KEY")

  case Base.decode64(records_key) do
    {:ok, seed} when byte_size(seed) == 32 and records_key != development_records_key -> :ok
    _invalid -> raise "environment variable RECORDS_SIGNING_KEY must be a new base64 32-byte key"
  end

  config :open_sbc, :records_signing_key, records_key

  config :open_sbc, OpenSbcWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [ip: {0, 0, 0, 0, 0, 0, 0, 0}],
    secret_key_base: secret_key_base

  config :open_sbc, :turnstile,
    site_key: required_env.("TURNSTILE_SITE_KEY"),
    secret_key: required_env.("TURNSTILE_SECRET_KEY"),
    hostnames: [host]

  config :open_sbc, OpenSbc.Mailer,
    adapter: Swoosh.Adapters.Resend,
    api_key: required_env.("RESEND_API_KEY")

  config :open_sbc, :mail_from, required_env.("MAIL_FROM")
end
