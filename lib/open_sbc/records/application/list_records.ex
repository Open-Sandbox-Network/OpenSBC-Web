defmodule OpenSbc.Records.Application.ListRecords do
  @moduledoc false

  alias OpenSbc.Records.Application.RecordRepository
  alias OpenSbc.Records.Domain.{Entry, RecordQuery}

  @page_size 30

  @type page :: %{
          entries: [Entry.t()],
          query: RecordQuery.t(),
          sandbox: RecordRepository.chain_sandbox() | nil,
          page: pos_integer(),
          has_next: boolean()
        }

  @spec call(map()) :: {:ok, page()} | {:error, :not_found}
  def call(params) when is_map(params) do
    repository = RecordRepository.impl()
    query = RecordQuery.from_params(params)

    with {:ok, sandbox} <- sandbox(repository, params["sandbox"]) do
      rows =
        repository.list(
          %{limit: @page_size + 1, offset: (query.page - 1) * @page_size}
          |> put_if(:kind, query.kind)
          |> put_if(:sandbox_id, sandbox && sandbox.id)
          |> put_if(:q, query.text)
          |> put_if(:sort, query.sort)
        )

      {:ok,
       %{
         entries: Enum.take(rows, @page_size),
         query: query,
         sandbox: sandbox,
         page: query.page,
         has_next: length(rows) > @page_size
       }}
    end
  end

  @spec recent(pos_integer()) :: [Entry.t()]
  def recent(limit), do: RecordRepository.impl().list(%{limit: limit, offset: 0})

  defp sandbox(_repository, slug) when slug in [nil, ""], do: {:ok, nil}

  defp sandbox(repository, slug) when is_binary(slug) and byte_size(slug) <= 200 do
    case repository.chain_by_slug(slug) do
      nil -> {:error, :not_found}
      sandbox -> {:ok, sandbox}
    end
  end

  defp sandbox(_repository, _slug), do: {:error, :not_found}

  defp put_if(map, _key, nil), do: map
  defp put_if(map, _key, ""), do: map
  defp put_if(map, key, value), do: Map.put(map, key, value)
end
