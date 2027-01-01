defmodule OpenSbc.Advertising.Infrastructure.EctoCampaignRepository do
  @moduledoc false

  @behaviour OpenSbc.Advertising.Application.CampaignRepository

  import Ecto.Query

  alias OpenSbc.Advertising.Infrastructure.{AdCampaignRecord, AdvertiserWalletRecord}
  alias OpenSbc.Community.Infrastructure.{JobRecord, UpdateRecord}
  alias OpenSbc.Directory.Infrastructure.{DirectoryEntryQuery, SandboxRecord}
  alias OpenSbc.Repo

  @impl true
  def create(sandbox_id, advertiser_id, "sandbox", target_id) when sandbox_id == target_id do
    if Repo.exists?(
         from(s in SandboxRecord,
           where: s.id == ^sandbox_id and s.published and is_nil(s.shut_down_on)
         )
       ) do
      insert_campaign(sandbox_id, advertiser_id, "sandbox", target_id)
    else
      {:error, :invalid_target}
    end
  end

  def create(sandbox_id, advertiser_id, "job", target_id) do
    today = Date.utc_today()

    if Repo.exists?(
         from(j in JobRecord,
           join: s in SandboxRecord,
           on: s.id == j.sandbox_id,
           where:
             j.id == ^target_id and j.sandbox_id == ^sandbox_id and j.status == "open" and
               (is_nil(j.deadline) or j.deadline >= ^today) and s.published and
               is_nil(s.shut_down_on)
         )
       ) do
      insert_campaign(sandbox_id, advertiser_id, "job", target_id)
    else
      {:error, :invalid_target}
    end
  end

  def create(sandbox_id, advertiser_id, "update", target_id) do
    if Repo.exists?(
         from(u in UpdateRecord,
           join: s in SandboxRecord,
           on: s.id == u.sandbox_id,
           where:
             u.id == ^target_id and u.sandbox_id == ^sandbox_id and u.status == "published" and
               s.published and is_nil(s.shut_down_on)
         )
       ) do
      insert_campaign(sandbox_id, advertiser_id, "update", target_id)
    else
      {:error, :invalid_target}
    end
  end

  def create(_sandbox_id, _advertiser_id, _target_type, _target_id),
    do: {:error, :invalid_target}

  @impl true
  def pause(sandbox_id, campaign_id) do
    case Repo.update_all(
           from(c in AdCampaignRecord,
             where: c.id == ^campaign_id and c.sandbox_id == ^sandbox_id and c.active
           ),
           set: [active: false, updated_at: DateTime.utc_now(:second)]
         ) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end

  @impl true
  def pause_for_advertiser(advertiser_id, campaign_id) do
    case Repo.update_all(
           from(c in AdCampaignRecord,
             where:
               c.id == ^campaign_id and c.advertiser_id == ^advertiser_id and c.active
           ),
           set: [active: false, updated_at: DateTime.utc_now(:second)]
         ) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end

  @impl true
  def list_for_sandbox(sandbox_id) do
    from(c in AdCampaignRecord,
      where: c.sandbox_id == ^sandbox_id,
      order_by: [desc: c.inserted_at],
      select: %{
        id: c.id,
        target_type: c.target_type,
        target_id: c.target_id,
        active: c.active,
        suspended: c.suspended
      }
    )
    |> Repo.all()
  end

  @impl true
  def list_for_advertiser(slug, advertiser_id) do
    case Repo.get_by(SandboxRecord, slug: slug) do
      nil ->
        {:error, :not_found}

      sandbox ->
        sandbox_name = sandbox.name
        campaigns =
          from(c in AdCampaignRecord,
            left_join: j in JobRecord,
            on: c.target_type == "job" and j.id == c.target_id and j.sandbox_id == c.sandbox_id,
            left_join: u in UpdateRecord,
            on:
              c.target_type == "update" and u.id == c.target_id and
                u.sandbox_id == c.sandbox_id,
            where: c.sandbox_id == ^sandbox.id and c.advertiser_id == ^advertiser_id,
            order_by: [desc: c.inserted_at],
            select: %{
              id: c.id,
              target_type: c.target_type,
              target_id: c.target_id,
              active: c.active,
              suspended: c.suspended,
              label:
                fragment(
                  "CASE WHEN ? = 'sandbox' THEN ? WHEN ? = 'job' THEN ? WHEN ? = 'update' THEN ? END",
                  c.target_type,
                  ^sandbox_name,
                  c.target_type,
                  j.title,
                  c.target_type,
                  u.title
                )
            }
          )
          |> Repo.all()

        {:ok, %{id: sandbox.id, name: sandbox.name, slug: sandbox.slug}, campaigns}
    end
  end

  @impl true
  def targets_for_sandbox(sandbox_id) do
    today = Date.utc_today()

    sandbox =
      from(s in SandboxRecord,
        where: s.id == ^sandbox_id and s.published and is_nil(s.shut_down_on),
        select: %{target_type: "sandbox", target_id: s.id, label: s.name}
      )
      |> Repo.all()

    jobs =
      from(j in JobRecord,
        join: s in SandboxRecord,
        on: s.id == j.sandbox_id,
        where:
          j.sandbox_id == ^sandbox_id and j.status == "open" and
            (is_nil(j.deadline) or j.deadline >= ^today) and s.published and
            is_nil(s.shut_down_on),
        select: %{target_type: "job", target_id: j.id, label: j.title}
      )
      |> Repo.all()

    updates =
      from(u in UpdateRecord,
        join: s in SandboxRecord,
        on: s.id == u.sandbox_id,
        where: u.sandbox_id == ^sandbox_id and u.status == "published",
        where: s.published and is_nil(s.shut_down_on),
        select: %{target_type: "update", target_id: u.id, label: u.title}
      )
      |> Repo.all()

    sandbox ++ jobs ++ updates
  end

  def featured(type, limit), do: featured(type, limit, nil)

  @impl true
  def featured(type, limit, minimum_balance) do
    case type do
      "sandbox" -> featured_sandbox(limit, minimum_balance)
      "job" -> featured_job(limit, minimum_balance)
      "update" -> featured_update(limit, minimum_balance)
      _other -> []
    end
  end

  defp featured_sandbox(limit, minimum_balance) do
    comparison_balance = minimum_balance || 0

    from(c in AdCampaignRecord,
      join: s in SandboxRecord,
      on: s.id == c.target_id,
      left_join: w in AdvertiserWalletRecord,
      on: w.user_id == c.advertiser_id,
      where:
        c.target_type == "sandbox" and not is_nil(c.advertiser_id) and
          c.sandbox_id == s.id and c.active and not c.suspended and
          s.published and
          (is_nil(^minimum_balance) or w.balance_microunits >= ^comparison_balance) and
          is_nil(s.shut_down_on),
      order_by: [desc: c.inserted_at, desc: c.id],
      limit: ^limit,
      select: %{
        campaign_id: c.id,
        advertiser_id: c.advertiser_id,
        title: s.name,
        subtitle: "Sponsored sandbox",
        path: fragment("'/sandboxes/' || ?", s.slug)
      }
    )
    |> Repo.all()
  end

  def featured_sandboxes(limit), do: featured_sandboxes(limit, nil)

  @impl true
  def featured_sandboxes(limit, minimum_balance) do
    comparison_balance = minimum_balance || 0

    campaign_ids =
      from(c in AdCampaignRecord,
        join: s in SandboxRecord,
        on: s.id == c.target_id,
        left_join: w in AdvertiserWalletRecord,
        on: w.user_id == c.advertiser_id,
        where:
          c.target_type == "sandbox" and not is_nil(c.advertiser_id) and
            c.sandbox_id == s.id and c.active and not c.suspended and
            s.published and
            (is_nil(^minimum_balance) or w.balance_microunits >= ^comparison_balance) and
            is_nil(s.shut_down_on),
        order_by: [desc: c.inserted_at, desc: c.id],
        limit: ^limit,
        select: {c.id, c.target_id, c.advertiser_id}
      )
      |> Repo.all()

    case campaign_ids do
      [] ->
        []

      campaigns ->
        ids = Enum.map(campaigns, &elem(&1, 1))

        entries =
          DirectoryEntryQuery.published()
          |> DirectoryEntryQuery.operating()
          |> where([sandbox: s], s.id in ^ids)
          |> DirectoryEntryQuery.entries(length(ids))

        entry_by_id = Map.new(entries, &{&1.id, &1})

        Enum.flat_map(campaigns, fn {campaign_id, sandbox_id, advertiser_id} ->
          case Map.fetch(entry_by_id, sandbox_id) do
            {:ok, entry} ->
              [%{campaign_id: campaign_id, advertiser_id: advertiser_id, entry: entry}]

            :error ->
              []
          end
        end)
    end
  end

  @impl true
  def destination(campaign_id) do
    result =
      from(c in AdCampaignRecord,
        join: s in SandboxRecord,
        on: s.id == c.sandbox_id,
        left_join: j in JobRecord,
        on: c.target_type == "job" and j.id == c.target_id and j.sandbox_id == s.id,
        left_join: u in UpdateRecord,
        on: c.target_type == "update" and u.id == c.target_id and u.sandbox_id == s.id,
        where: c.id == ^campaign_id and s.published and is_nil(s.shut_down_on),
        select:
          fragment(
            "CASE WHEN ? = 'sandbox' THEN '/sandboxes/' || ? WHEN ? = 'job' THEN '/jobs/' || ? WHEN ? = 'update' THEN '/sandboxes/' || ? || '/updates/' || ? END",
            c.target_type,
            s.slug,
            c.target_type,
            j.id,
            c.target_type,
            s.slug,
            u.id
          )
      )
      |> Repo.one()

    if is_binary(result), do: {:ok, result}, else: {:error, :not_found}
  end

  defp featured_job(limit, minimum_balance) do
    today = Date.utc_today()
    comparison_balance = minimum_balance || 0

    from(c in AdCampaignRecord,
      join: j in JobRecord,
      on: j.id == c.target_id,
      join: s in SandboxRecord,
      on: s.id == j.sandbox_id,
      left_join: w in AdvertiserWalletRecord,
      on: w.user_id == c.advertiser_id,
      where:
        c.target_type == "job" and not is_nil(c.advertiser_id) and
          c.sandbox_id == j.sandbox_id and c.active and not c.suspended and
          (is_nil(^minimum_balance) or w.balance_microunits >= ^comparison_balance) and
          j.status == "open" and (is_nil(j.deadline) or j.deadline >= ^today) and s.published and
          is_nil(s.shut_down_on),
      order_by: [desc: c.inserted_at, desc: c.id],
      limit: ^limit,
      select: %{
        campaign_id: c.id,
        advertiser_id: c.advertiser_id,
        title: j.title,
        subtitle: "Sponsored role",
        path: fragment("'/jobs/' || ?", j.id)
      }
    )
    |> Repo.all()
  end

  defp featured_update(limit, minimum_balance) do
    comparison_balance = minimum_balance || 0

    from(c in AdCampaignRecord,
      join: u in UpdateRecord,
      on: u.id == c.target_id,
      join: s in SandboxRecord,
      on: s.id == u.sandbox_id,
      left_join: w in AdvertiserWalletRecord,
      on: w.user_id == c.advertiser_id,
      where:
        c.target_type == "update" and not is_nil(c.advertiser_id) and
          c.sandbox_id == u.sandbox_id and c.active and
          not c.suspended and
          (is_nil(^minimum_balance) or w.balance_microunits >= ^comparison_balance) and
          u.status == "published" and s.published and is_nil(s.shut_down_on),
      order_by: [desc: c.inserted_at, desc: c.id],
      limit: ^limit,
      select: %{
        campaign_id: c.id,
        advertiser_id: c.advertiser_id,
        title: u.title,
        subtitle: "Sponsored update",
        path: fragment("'/sandboxes/' || ? || '/updates/' || ?", s.slug, u.id)
      }
    )
    |> Repo.all()
  end

  @impl true
  def list_admin(page, limit) do
    from(c in AdCampaignRecord,
      join: s in SandboxRecord,
      on: s.id == c.sandbox_id,
      left_join: j in JobRecord,
      on: c.target_type == "job" and j.id == c.target_id and j.sandbox_id == s.id,
      left_join: u in UpdateRecord,
      on: c.target_type == "update" and u.id == c.target_id and u.sandbox_id == s.id,
      order_by: [desc: c.inserted_at, desc: c.id],
      limit: ^limit,
      offset: ^((page - 1) * (limit - 1)),
      select: %{
        id: c.id,
        sandbox_name: s.name,
        sandbox_slug: s.slug,
        target_type: c.target_type,
        target_id: c.target_id,
        target_title:
          fragment(
            "CASE WHEN ? = 'sandbox' THEN ? WHEN ? = 'job' THEN ? WHEN ? = 'update' THEN ? END",
            c.target_type,
            s.name,
            c.target_type,
            j.title,
            c.target_type,
            u.title
          ),
        active: c.active,
        suspended: c.suspended
      }
    )
    |> Repo.all()
  end

  @impl true
  def set_suspended(id, suspended) do
    case Repo.update_all(from(c in AdCampaignRecord, where: c.id == ^id),
           set: [suspended: suspended, updated_at: DateTime.utc_now(:second)]
         ) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end

  defp insert_campaign(sandbox_id, advertiser_id, target_type, target_id) do
    case Repo.get_by(AdCampaignRecord, target_type: target_type, target_id: target_id) do
      %AdCampaignRecord{sandbox_id: ^sandbox_id, active: false} = campaign ->
        campaign
        |> Ecto.Changeset.change(active: true, advertiser_id: advertiser_id)
        |> Repo.update!()

        {:ok, campaign.id}

      %AdCampaignRecord{} ->
        {:error, :already_promoted}

      nil ->
        insert_new_campaign(sandbox_id, advertiser_id, target_type, target_id)
    end
  end

  defp insert_new_campaign(sandbox_id, advertiser_id, target_type, target_id) do
    changeset =
      AdCampaignRecord.changeset(%AdCampaignRecord{}, %{
        sandbox_id: sandbox_id,
        advertiser_id: advertiser_id,
        target_type: target_type,
        target_id: target_id
      })

    case Repo.insert(changeset) do
      {:ok, campaign} -> {:ok, campaign.id}
      {:error, _changeset} -> {:error, :already_promoted}
    end
  end
end
