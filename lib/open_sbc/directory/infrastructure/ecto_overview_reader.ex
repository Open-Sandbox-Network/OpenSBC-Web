defmodule OpenSbc.Directory.Infrastructure.EctoOverviewReader do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.OverviewReader

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Infrastructure.ScreenshotRecord
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo

  @screenshot_limit 24

  @impl true
  def screenshots(sandbox_id) do
    Repo.all(
      from shot in ScreenshotRecord,
        join: m in MediaRecord,
        on: m.id == shot.media_id,
        where: shot.sandbox_id == ^sandbox_id,
        order_by: [asc: shot.position, asc: shot.id],
        limit: ^@screenshot_limit,
        select: %{
          id: shot.id,
          file: coalesce(m.display_file, m.original_file),
          original_file: m.original_file,
          caption: shot.caption,
          width: m.width,
          height: m.height
        }
    )
  end

  @impl true
  def member_profile(user_id) do
    Repo.one(
      from u in UserRecord,
        left_join: m in MediaRecord,
        on: m.id == u.avatar_media_id,
        where: u.id == ^user_id,
        select: %{
          username: u.username,
          display_name: u.display_name,
          avatar_file: coalesce(m.display_file, m.original_file)
        }
    )
  end
end
