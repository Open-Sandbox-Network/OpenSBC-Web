defmodule OpenSbc.Site.Infrastructure.EctoBannerRepository do
  @moduledoc false

  @behaviour OpenSbc.Site.Application.BannerRepository

  import Ecto.Query

  alias OpenSbc.Repo
  alias OpenSbc.Site.Domain.Banner
  alias OpenSbc.Site.Infrastructure.BannerRecord

  @impl true
  def active do
    query = from b in BannerRecord, where: b.active, order_by: [desc: b.updated_at], limit: 1

    case Repo.one(query) do
      nil -> nil
      record -> to_domain(record)
    end
  end

  def to_domain(%BannerRecord{} = record) do
    %Banner{
      id: record.id,
      message: record.message,
      level: record.level,
      link_url: record.link_url,
      link_label: record.link_label,
      active: record.active
    }
  end
end
