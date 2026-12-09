defmodule OpenSbcWeb.TechnologyController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Technologies.Application.{ShowTechnology, ShowTechnologyStatistics}

  def index(conn, params) do
    {:ok, page} = ShowTechnologyStatistics.call(params["q"])

    conn
    |> put_page(
      page_title: "Technologies",
      page_description: "Engines and technologies used by sandboxes on the OpenSBC Index.",
      section: :technologies,
      canonical_path: "/technologies"
    )
    |> render(:index, page: page)
  end

  def show(conn, %{"slug" => slug}) do
    case ShowTechnology.call(slug) do
      {:ok, page} ->
        name = page.technology.name

        conn
        |> put_page(
          page_title: "#{name} · Technologies",
          page_description: "Sandboxes on the OpenSBC Index built with #{name}.",
          section: :technologies,
          canonical_path: "/technologies/" <> page.technology.slug
        )
        |> render(:show, page: page)

      {:error, :not_found} ->
        not_found(conn)
    end
  end
end
