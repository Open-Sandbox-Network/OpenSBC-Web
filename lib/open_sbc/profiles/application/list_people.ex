defmodule OpenSbc.Profiles.Application.ListPeople do
  @moduledoc false

  alias OpenSbc.Profiles.Application.ProfileRepository
  alias OpenSbc.Profiles.Domain.Person

  @page_size 24

  @type result :: %{
          query: String.t(),
          people: [Person.t()],
          total: non_neg_integer(),
          page: pos_integer(),
          has_next: boolean()
        }

  @spec call(term(), pos_integer()) :: {:ok, result()}
  def call(query, page) when is_integer(page) and page >= 1 do
    text = Person.search_query(query)

    {rows, total} =
      ProfileRepository.impl().search_people(text, (page - 1) * @page_size, @page_size + 1)

    {:ok,
     %{
       query: text,
       people: rows |> Enum.take(@page_size) |> Enum.map(&Person.from_row/1),
       total: total,
       page: page,
       has_next: length(rows) > @page_size
     }}
  end
end
