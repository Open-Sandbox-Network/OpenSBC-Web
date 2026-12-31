defmodule OpenSbcWeb.PeopleController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Profiles.Application.ListPeople
  alias OpenSbc.Profiles.Domain.PeopleFilters

  def index(conn, params) do
    {:ok, result} = ListPeople.call(params, page_number(params))

    conn
    |> put_page(
      page_title: "People",
      page_description: "Members of the OpenSBC Index.",
      section: :people,
      canonical_path: ~p"/people"
    )
    |> render(:index, Map.put(result, :filter_params, PeopleFilters.to_params(result.filters)))
  end
end
