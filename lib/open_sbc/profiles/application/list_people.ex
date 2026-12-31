defmodule OpenSbc.Profiles.Application.ListPeople do
  @moduledoc false

  alias OpenSbc.Profiles.Application.ProfileRepository
  alias OpenSbc.Profiles.Domain.{PeopleFilters, Person}

  @page_size 24

  @type result :: %{
          filters: PeopleFilters.t(),
          people: [Person.t()],
          total: non_neg_integer(),
          page: pos_integer(),
          has_next: boolean()
        }

  @spec call(map(), pos_integer()) :: {:ok, result()}
  def call(params, page) when is_map(params) and is_integer(page) and page >= 1 do
    filters = PeopleFilters.from_params(params)

    {rows, total} =
      ProfileRepository.impl().search_people(filters, (page - 1) * @page_size, @page_size + 1)

    {:ok,
     %{
       filters: filters,
       people: rows |> Enum.take(@page_size) |> Enum.map(&Person.from_row/1),
       total: total,
       page: page,
       has_next: length(rows) > @page_size
     }}
  end
end
