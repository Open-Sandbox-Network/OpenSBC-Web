defmodule OpenSbc.Community.Application.Admin.ListOwnerContent do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.Admin.AdminContentReader
  alias OpenSbc.Community.Domain.Admin.ActivityLabel
  alias OpenSbc.Site.Domain.Admin.{Input, Page}

  @per_page 20
  @views ["updates", "jobs", "activity"]

  @spec call(Viewer.t() | nil, term(), pos_integer()) ::
          {:ok, %{view: String.t(), rows: [map()], page: pos_integer(), has_next: boolean()}}
          | {:error, :forbidden}
  def call(viewer, view, page) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      view = Input.choice(view, @views, "updates")
      rows = read(view, Page.offset(page, @per_page), @per_page + 1)
      {rows, has_next} = Page.split(rows, @per_page)
      {:ok, %{view: view, rows: rows, page: page, has_next: has_next}}
    end
  end

  defp read("jobs", offset, limit), do: AdminContentReader.impl().jobs(offset, limit)

  defp read("activity", offset, limit) do
    rows = AdminContentReader.impl().activity(offset, limit)
    Enum.map(rows, &Map.put(&1, :label, ActivityLabel.text(&1.action)))
  end

  defp read(_view, offset, limit), do: AdminContentReader.impl().updates(offset, limit)
end
