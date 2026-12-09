defmodule OpenSbc.LegacyImport.Infrastructure.Importer do
  @moduledoc false

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.{
    AuthEventRecord,
    DiscordLinkRecord,
    PasskeyRecord,
    RecoveryCodeRecord,
    TotpRecord,
    UserRecord
  }

  alias OpenSbc.Community.Infrastructure.{
    CommentRecord,
    JobRecord,
    ReactionRecord,
    SuggestionRecord,
    SuggestionVoteRecord,
    UpdateCommentRecord,
    UpdateRecord
  }

  alias OpenSbc.Directory.Domain.Naming

  alias OpenSbc.Directory.Infrastructure.{
    OwnerActivityRecord,
    OwnerRecord,
    SandboxRecord,
    ScreenshotRecord,
    SourceLinkRecord
  }

  alias OpenSbc.Media.Domain.ImageFormat
  alias OpenSbc.Media.Infrastructure.{FfmpegImageProcessor, FileMediaStore, MediaRecord}
  alias OpenSbc.Profiles.Infrastructure.{SandboxProfileRecord, UserSourceLinkRecord, VouchRecord}
  alias OpenSbc.Repo
  alias OpenSbc.Reviews.Infrastructure.{ReviewRecord, ReviewVoteRecord}
  alias OpenSbc.Site.Infrastructure.BannerRecord

  alias OpenSbc.Technologies.Infrastructure.{
    AssignmentRecord,
    CategoryRecord,
    TechnologyRecord
  }

  alias OpenSbc.Technologies.Infrastructure.SuggestionRecord, as: TechnologySuggestionRecord
  alias OpenSbc.Technologies.Infrastructure.SuggestionVoteRecord, as: TechnologyVoteRecord

  @chunk_size 150
  @owner_user_id 1

  @pillar_categories %{
    "frontend" => "frontend",
    "backend" => "backend",
    "renderer" => "rendering",
    "client" => "client",
    "studio" => "studio",
    "server" => "game-server"
  }

  @spec run(Path.t()) :: {:ok, %{String.t() => non_neg_integer()}} | {:error, String.t()}
  def run(export_path) do
    cond do
      not File.regular?(export_path) ->
        {:error, "The export file #{export_path} does not exist."}

      Repo.exists?(UserRecord) ->
        {:error, "The database already holds users. Import into an empty database."}

      true ->
        media_count = import_media(export_path)
        import_rows(export_path, media_count)
    end
  end

  defp import_media(export_path) do
    export_path
    |> rows_of("media_assets")
    |> Task.async_stream(&media_row/1,
      max_concurrency: System.schedulers_online(),
      timeout: 120_000
    )
    |> Stream.map(fn {:ok, row} -> row end)
    |> Stream.chunk_every(@chunk_size)
    |> Enum.reduce(0, fn chunk, count ->
      Repo.insert_all(MediaRecord, chunk)
      count + length(chunk)
    end)
  end

  defp media_row(legacy) do
    original = Base.decode64!(legacy["data"])

    format =
      case ImageFormat.detect(original) do
        {:ok, format} -> format
        {:error, _} -> raise "media #{legacy["id"]} is not a supported image"
      end

    original_file = ImageFormat.content_file_name(original, format)
    :ok = FileMediaStore.put(original_file, original)

    {display_file, display_size} =
      case legacy["avif_data"] do
        encoded when is_binary(encoded) and encoded != "" ->
          display = Base.decode64!(encoded)
          display_file = ImageFormat.content_file_name(display, :avif)
          :ok = FileMediaStore.put(display_file, display)
          {display_file, byte_size(display)}

        _ ->
          {nil, nil}
      end

    path = Path.join(Application.fetch_env!(:open_sbc, :media_path), original_file)

    {width, height} =
      case FfmpegImageProcessor.inspect_image(path) do
        {:ok, %{width: width, height: height}} -> {width, height}
        {:error, _reason} -> {nil, nil}
      end

    %{
      id: String.downcase(legacy["id"]),
      original_file: original_file,
      original_type: ImageFormat.mime_type(format),
      original_size: byte_size(original),
      display_file: display_file,
      display_size: display_size,
      width: width,
      height: height,
      inserted_at: timestamp(legacy["created_at"])
    }
  end

  defp import_rows(export_path, media_count) do
    categories = Repo.all(from c in CategoryRecord, select: {c.slug, c.id}) |> Map.new()

    initial = %{
      counts: %{"media_assets" => media_count},
      slugs: MapSet.new(),
      review_ids: %{},
      next_review_id: 1,
      category_links: MapSet.new(),
      categories: categories
    }

    Repo.transaction(
      fn ->
        state =
          export_path
          |> File.stream!(:line)
          |> Stream.map(&parse_line/1)
          |> Stream.reject(fn {table, _row} -> table == "media_assets" end)
          |> Stream.chunk_by(fn {table, _row} -> table end)
          |> Stream.flat_map(&Enum.chunk_every(&1, @chunk_size))
          |> Enum.reduce(initial, &insert_chunk/2)

        links =
          for {technology_id, category_id} <- state.category_links,
              do: %{technology_id: technology_id, category_id: category_id}

        links
        |> Enum.chunk_every(@chunk_size)
        |> Enum.each(&Repo.insert_all("technology_category_links", &1))

        Map.put(state.counts, "technology_category_links", length(links))
      end,
      timeout: :infinity
    )
    |> case do
      {:ok, counts} -> {:ok, counts}
      {:error, reason} -> {:error, inspect(reason)}
    end
  end

  defp rows_of(export_path, wanted_table) do
    export_path
    |> File.stream!(:line)
    |> Stream.filter(&String.starts_with?(&1, wanted_table <> "\t"))
    |> Stream.map(fn line -> line |> parse_line() |> elem(1) end)
  end

  defp parse_line(line) do
    [table, json] = line |> String.trim_trailing("\n") |> String.split("\t", parts: 2)
    {table, JSON.decode!(json)}
  end

  defp insert_chunk([{table, _} | _] = chunk, state) do
    rows = Enum.map(chunk, &elem(&1, 1))
    {schema, mapped, state} = map_rows(table, rows, state)
    Repo.insert_all(schema, mapped)
    update_in(state, [:counts, table], &((&1 || 0) + length(mapped)))
  end

  defp map_rows("users", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          id: row["id"],
          username: row["username"],
          password_hash: row["password_hash"],
          role: role(row["id"], row["role"]),
          display_name: blank_to_nil(row["display_name"]),
          bio: blank_to_nil(row["bio"]),
          avatar_media_id: media_id(row["avatar_media_id"]),
          banner_media_id: media_id(row["banner_media_id"]),
          suggestions_banned: flag(row["suggestions_banned"]),
          initiative_member: flag(row["initiative_member"]),
          email: row["email"] && String.downcase(row["email"]),
          email_verified_at: timestamp(row["email_verified_at"]),
          listing_limit: nil,
          inserted_at: timestamp(row["created_at"]),
          updated_at: timestamp(row["created_at"])
        }
      end)

    {UserRecord, mapped, state}
  end

  defp map_rows("sandboxes", rows, state) do
    {mapped, slugs} =
      Enum.map_reduce(rows, state.slugs, fn row, slugs ->
        slug = Naming.unique_slug(row["name"], &MapSet.member?(slugs, &1))
        created_at = timestamp(row["created_at"]) || now()

        sandbox = %{
          id: row["id"],
          name: String.trim(row["name"]),
          slug: slug,
          description: blank_to_nil(row["description"]),
          tags: blank_to_nil(row["tags"]),
          website_url: blank_to_nil(row["website_url"]) || blank_to_nil(row["url"]),
          website_status: row["website_status"] || "Unknown",
          client_status: row["client_status"] || "Unknown",
          dimension: row["dimension"] || "3D",
          access_stage: row["access_stage"] || "Open",
          notice: row["notice"] || "none",
          community_notice: blank_to_nil(row["community_notice"]),
          discord_invite: Naming.discord_invite_code(row["vanity_invite"]),
          community_url: blank_to_nil(row["alt_invite_url"]),
          icon_media_id: media_id(row["icon_media_id"]),
          banner_media_id: media_id(row["banner_media_id"]),
          published: true,
          locked: false,
          inserted_at: created_at,
          updated_at: created_at
        }

        {sandbox, MapSet.put(slugs, slug)}
      end)

    {SandboxRecord, mapped, %{state | slugs: slugs}}
  end

  defp map_rows("sandbox_owners", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          sandbox_id: row["sandbox_id"],
          user_id: row["user_id"],
          assigned_by_id: row["assigned_by"],
          assigned_at: timestamp(row["assigned_at"]),
          active: flag(row["active"]),
          publishing_suspended: flag(row["publishing_suspended"])
        }
      end)

    {OwnerRecord, mapped, state}
  end

  defp map_rows("owner_activity_log", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        Map.take(row, ~w(id user_id sandbox_id action target_type target_id details))
        |> atomize()
        |> Map.put(:inserted_at, timestamp(row["created_at"]))
      end)

    {OwnerActivityRecord, mapped, state}
  end

  defp map_rows("sandbox_screenshots", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          id: row["id"],
          sandbox_id: row["sandbox_id"],
          media_id: media_id(row["media_id"]),
          caption: blank_to_nil(row["caption"]),
          position: row["position"],
          created_by_id: row["created_by"],
          inserted_at: timestamp(row["created_at"])
        }
      end)

    {ScreenshotRecord, mapped, state}
  end

  defp map_rows("sandbox_source_links", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        Map.take(row, ~w(id sandbox_id url host forge handle repo label))
        |> atomize()
        |> Map.merge(%{added_by_id: row["added_by"], inserted_at: timestamp(row["created_at"])})
      end)

    {SourceLinkRecord, mapped, state}
  end

  defp map_rows("ratings", rows, state) do
    {mapped, state} =
      Enum.map_reduce(rows, state, fn row, state ->
        id = state.next_review_id

        review = %{
          id: id,
          sandbox_id: row["sandbox_id"],
          user_id: row["user_id"],
          rating: row["rating"],
          title: blank_to_nil(row["review_title"]),
          body: blank_to_nil(row["review_body"]),
          pros: blank_to_nil(row["pros"]),
          cons: blank_to_nil(row["cons"]),
          personal_experience: blank_to_nil(row["personal_experience"]),
          featured: flag(row["is_featured"]),
          owner_response: blank_to_nil(row["owner_response"]),
          owner_response_by_id: row["owner_response_by"],
          owner_response_at: timestamp(row["owner_response_at"]),
          written_at: timestamp(row["updated_at"]),
          inserted_at: timestamp(row["created_at"]),
          updated_at: timestamp(row["updated_at"])
        }

        state = %{
          state
          | next_review_id: id + 1,
            review_ids: Map.put(state.review_ids, {row["sandbox_id"], row["user_id"]}, id)
        }

        {review, state}
      end)

    {ReviewRecord, mapped, state}
  end

  defp map_rows("review_votes", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          review_id: Map.fetch!(state.review_ids, {row["sandbox_id"], row["review_user_id"]}),
          user_id: row["voter_user_id"],
          inserted_at: timestamp(row["created_at"])
        }
      end)

    {ReviewVoteRecord, mapped, state}
  end

  defp map_rows("comments", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        Map.take(row, ~w(id sandbox_id user_id body))
        |> atomize()
        |> Map.put(:inserted_at, timestamp(row["created_at"]))
      end)

    {CommentRecord, mapped, state}
  end

  defp map_rows("sandbox_updates", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        Map.take(row, ~w(id sandbox_id author_id title content status))
        |> atomize()
        |> Map.merge(%{
          cover_media_id: media_id(row["cover_media_id"]),
          published_at: timestamp(row["published_at"]),
          inserted_at: timestamp(row["created_at"]),
          updated_at: timestamp(row["updated_at"])
        })
      end)

    {UpdateRecord, mapped, state}
  end

  defp map_rows("sandbox_update_comments", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        Map.take(row, ~w(id update_id author_id content))
        |> atomize()
        |> Map.put(:inserted_at, timestamp(row["created_at"]))
      end)

    {UpdateCommentRecord, mapped, state}
  end

  defp map_rows("sandbox_update_reactions", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        Map.take(row, ~w(update_id user_id reaction))
        |> atomize()
        |> Map.put(:inserted_at, timestamp(row["created_at"]))
      end)

    {ReactionRecord, mapped, state}
  end

  defp map_rows("sandbox_jobs", rows, state) do
    fields =
      ~w(id sandbox_id author_id position_type custom_position title description requirements additional_info application_method compensation_type compensation_details status)

    mapped =
      Enum.map(rows, fn row ->
        Map.take(row, fields)
        |> atomize()
        |> Map.merge(%{
          deadline: row["deadline"] && Date.from_iso8601!(row["deadline"]),
          closed_at: timestamp(row["closed_at"]),
          inserted_at: timestamp(row["created_at"]),
          updated_at: timestamp(row["updated_at"])
        })
      end)

    {JobRecord, mapped, state}
  end

  defp map_rows("sandbox_suggestions", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        Map.take(row, ~w(id sandbox_id user_id title details source_url status))
        |> atomize()
        |> Map.merge(%{
          reviewed_by_id: row["reviewed_by"],
          reviewed_at: timestamp(row["reviewed_at"]),
          inserted_at: timestamp(row["created_at"]),
          updated_at: timestamp(row["updated_at"])
        })
      end)

    {SuggestionRecord, mapped, state}
  end

  defp map_rows("sandbox_suggestion_votes", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          suggestion_id: row["suggestion_id"],
          user_id: row["user_id"],
          inserted_at: timestamp(row["created_at"])
        }
      end)

    {SuggestionVoteRecord, mapped, state}
  end

  defp map_rows("technologies", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          id: row["id"],
          name: row["name"],
          slug: row["slug"],
          icon_media_id: media_id(row["icon_media_id"]),
          created_by_id: row["created_by"],
          inserted_at: timestamp(row["created_at"]),
          updated_at: timestamp(row["updated_at"])
        }
      end)

    {TechnologyRecord, mapped, state}
  end

  defp map_rows("sandbox_technologies", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          sandbox_id: row["sandbox_id"],
          technology_id: row["technology_id"],
          category_id: pillar_category(row["pillar"], state.categories),
          assigned_by_id: row["assigned_by"],
          inserted_at: timestamp(row["created_at"])
        }
      end)

    links =
      Enum.reduce(mapped, state.category_links, fn assignment, links ->
        MapSet.put(links, {assignment.technology_id, assignment.category_id})
      end)

    {AssignmentRecord, mapped, %{state | category_links: links}}
  end

  defp map_rows("technology_suggestions", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          id: row["id"],
          sandbox_id: row["sandbox_id"],
          user_id: row["user_id"],
          technology_id: row["technology_id"],
          proposed_name: row["proposed_name"],
          proposed_slug: row["proposed_slug"],
          category_id: pillar_category(row["pillar"], state.categories),
          note: blank_to_nil(row["note"]),
          source_url: blank_to_nil(row["source_url"]),
          status: row["status"],
          decline_reason: blank_to_nil(row["decline_reason"]),
          resolved_technology_id: row["resolved_technology_id"],
          reviewed_by_id: row["reviewed_by"],
          reviewed_at: timestamp(row["reviewed_at"]),
          inserted_at: timestamp(row["created_at"]),
          updated_at: timestamp(row["updated_at"])
        }
      end)

    {TechnologySuggestionRecord, mapped, state}
  end

  defp map_rows("technology_suggestion_votes", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          suggestion_id: row["suggestion_id"],
          user_id: row["user_id"],
          inserted_at: timestamp(row["created_at"])
        }
      end)

    {TechnologyVoteRecord, mapped, state}
  end

  defp map_rows("user_totp", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          user_id: row["user_id"],
          secret: row["secret"],
          confirmed_at: timestamp(row["confirmed_at"]),
          last_used_step: row["last_used_step"],
          inserted_at: timestamp(row["created_at"])
        }
      end)

    {TotpRecord, mapped, state}
  end

  defp map_rows("totp_recovery_codes", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          id: row["id"],
          user_id: row["user_id"],
          code_hash: row["code_hash"],
          used_at: timestamp(row["used_at"]),
          inserted_at: timestamp(row["created_at"])
        }
      end)

    {RecoveryCodeRecord, mapped, state}
  end

  defp map_rows("user_passkeys", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        Map.take(
          row,
          ~w(id user_id credential_id name algorithm public_key_jwk sign_count transports aaguid)
        )
        |> atomize()
        |> Map.merge(%{
          backed_up: flag(row["backed_up"]),
          last_used_at: timestamp(row["last_used_at"]),
          inserted_at: timestamp(row["created_at"])
        })
      end)

    {PasskeyRecord, mapped, state}
  end

  defp map_rows("user_discord_links", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        Map.take(row, ~w(user_id discord_user_id discord_username discord_global_name))
        |> atomize()
        |> Map.put(:linked_at, timestamp(row["linked_at"]))
      end)

    {DiscordLinkRecord, mapped, state}
  end

  defp map_rows("user_sandbox_profiles", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          user_id: row["user_id"],
          sandbox_id: row["sandbox_id"],
          favourite: flag(row["is_favorite"]),
          sandbox_username: blank_to_nil(row["sandbox_username"]),
          profile_url: blank_to_nil(row["profile_url"]),
          updated_at: timestamp(row["updated_at"])
        }
      end)

    {SandboxProfileRecord, mapped, state}
  end

  defp map_rows("user_source_links", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        Map.take(row, ~w(id user_id url host forge handle repo label))
        |> atomize()
        |> Map.put(:inserted_at, timestamp(row["created_at"]))
      end)

    {UserSourceLinkRecord, mapped, state}
  end

  defp map_rows("user_vouches", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        %{
          voucher_id: row["voucher_id"],
          vouched_id: row["vouched_id"],
          note: blank_to_nil(row["note"]),
          inserted_at: timestamp(row["created_at"])
        }
      end)

    {VouchRecord, mapped, state}
  end

  defp map_rows("site_banners", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        Map.take(row, ~w(id message level link_url link_label))
        |> atomize()
        |> Map.merge(%{
          active: flag(row["active"]),
          created_by_id: row["created_by"],
          inserted_at: timestamp(row["created_at"]),
          updated_at: timestamp(row["updated_at"])
        })
      end)

    {BannerRecord, mapped, state}
  end

  defp map_rows("auth_events", rows, state) do
    mapped =
      Enum.map(rows, fn row ->
        Map.take(row, ~w(id user_id username event outcome reason ip user_agent))
        |> atomize()
        |> Map.put(:inserted_at, timestamp(row["created_at"]))
      end)

    {AuthEventRecord, mapped, state}
  end

  defp role(@owner_user_id, _legacy_role), do: "owner"
  defp role(_id, "admin"), do: "admin"
  defp role(_id, _legacy_role), do: "user"

  defp pillar_category(pillar, categories) do
    categories |> Map.fetch!(Map.fetch!(@pillar_categories, pillar))
  end

  defp media_id(nil), do: nil
  defp media_id(id), do: String.downcase(id)

  defp flag(value), do: value in [1, true, "1", "true"]

  defp blank_to_nil(nil), do: nil

  defp blank_to_nil(value) when is_binary(value) do
    if String.trim(value) == "", do: nil, else: value
  end

  defp atomize(map), do: Map.new(map, fn {key, value} -> {String.to_atom(key), value} end)

  defp timestamp(nil), do: nil

  defp timestamp(value) do
    value
    |> String.slice(0, 19)
    |> NaiveDateTime.from_iso8601!()
    |> DateTime.from_naive!("Etc/UTC")
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
