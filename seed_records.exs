defmodule OpenSbc.SeedRecords do
  @moduledoc false

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Records.Application.AppendEntry
  alias OpenSbc.Repo

  def run do
    # Icon media records pointing at existing static images (served via /media plug only for
    # real uploads; for seeding we point at files we copy into the media dir).
    media_dir = Application.fetch_env!(:open_sbc, :media_path)
    File.mkdir_p!(media_dir)

    icon_files =
      for {name, source} <- [
            {"seed-icon-brick.svg", "priv/static/images/brand/icon.svg"},
            {"seed-icon-blop.svg", "priv/static/images/default-avatar.svg"},
            {"seed-icon-beta.svg", "priv/static/images/star.svg"}
          ] do
        File.cp!(source, Path.join(media_dir, name))

        Repo.insert!(%MediaRecord{
          id: name,
          original_file: name,
          original_type: "image/svg+xml",
          original_size: 100,
          display_file: name,
          display_size: 100,
          width: 64,
          height: 64
        })

        name
      end

    [brick_icon, blop_icon, beta_icon] = icon_files

    sandboxes = [
      %{name: "BrickPlanet", slug: "brickplanet", icon: brick_icon, dimension: "3D"},
      %{name: "Bloplo", slug: "bloplo", icon: blop_icon, dimension: "2D"},
      %{name: "BETASANTRIXA", slug: "betasantrixa", icon: beta_icon, dimension: "3D"}
    ]

    Enum.each(sandboxes, fn attrs ->
      Repo.insert!(%SandboxRecord{
        name: attrs.name,
        slug: attrs.slug,
        description: "A seeded sandbox for testing the records page.",
        published: true,
        icon_media_id: attrs.icon,
        dimension: attrs.dimension,
        access_stage: "Open",
        inserted_at: DateTime.utc_now() |> DateTime.truncate(:second),
        updated_at: DateTime.utc_now() |> DateTime.truncate(:second)
      })
    end)

    now = DateTime.utc_now() |> DateTime.truncate(:second)

    brick = Repo.get_by!(SandboxRecord, slug: "brickplanet")
    blop = Repo.get_by!(SandboxRecord, slug: "bloplo")
    beta = Repo.get_by!(SandboxRecord, slug: "betasantrixa")

    entries = [
      {brick.id, :statement, "BrickPlanet is now listed on OpenSBC",
       "We are excited to announce that BrickPlanet is now part of the OpenSBC index.\n\nThis statement is signed by the team.", nil, 30},
      {brick.id, :policy_change, "Privacy policy changed",
       "We updated our privacy policy to clarify how gameplay telemetry is handled.", nil, 25},
      {brick.id, :policy_change, "Terms of service changed", nil, nil, 20},
      {brick.id, :event, "One million blocks placed", "The community placed the one millionth block today.", ~D[2026-12-20], 15},
      {brick.id, :correction, "Correcting yesterday's event record",
       "The previous record said two million blocks. The correct figure is one million.", nil, 10},
      {blop.id, :statement, "Bloplo joins the index", nil, nil, 28},
      {blop.id, :policy_change, "Privacy policy changed", nil, nil, 22},
      {blop.id, :policy_change, "Terms of service changed", nil, nil, 18},
      {blop.id, :shutdown, "Bloplo is shutting down",
       "After five years, we are closing Bloplo. Thank you to everyone who played.", ~D[2026-12-26], 5},
      {beta.id, :statement, "BETASANTRIXA beta begins", nil, nil, 12},
      {beta.id, :transfer, "@Administrator approved the ownership claim of @Nicecoolboy", nil, nil, 3}
    ]

    Enum.each(entries, fn {sandbox_id, kind, title, body, occurred_on, days_ago} ->
      recorded_at = DateTime.add(now, -days_ago * 86_400, :second)

      case AppendEntry.call(sandbox_id, %{
             kind: kind,
             title: title,
             body: body,
             occurred_on: occurred_on,
             corrects_sequence: nil,
             signers: []
           }, recorded_at) do
        {:ok, entry} -> IO.puts("seeded ##{entry.sequence} #{kind}: #{title}")
        other -> IO.puts("FAILED #{kind}: #{inspect(other)}")
      end
    end)

    IO.puts("done")
  end
end

OpenSbc.SeedRecords.run()
