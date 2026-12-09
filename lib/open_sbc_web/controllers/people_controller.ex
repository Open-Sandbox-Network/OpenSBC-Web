defmodule OpenSbcWeb.PeopleController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Profiles.Application.ListPeople

  def index(conn, params) do
    {:ok, result} = ListPeople.call(params["q"], page_number(params))

    conn
    |> put_page(
      page_title: "People",
      page_description: "Members of the OpenSBC Index.",
      section: :people,
      canonical_path: ~p"/people"
    )
    |> render(:index, result)
  end
end
