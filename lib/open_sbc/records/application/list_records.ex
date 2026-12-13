defmodule OpenSbc.Records.Application.ListRecords do
  @moduledoc false

  alias OpenSbc.Records.Application.RecordRepository
  alias OpenSbc.Records.Domain.Entry

  @page_size 30

  @type page :: %{
          entries: [Entry.t()],
          kind: Entry.kind() | nil,
          sandbox: RecordRepository.chain_sandbox() | nil,
          page: pos_integer(),
          has_next: boolean()
        }

  @spec call(map()) :: {:ok, page()} | {:error, :not_found}
  def call(params) when is_map(params) do
    repository = RecordRepository.impl()
    kind = Entry.kind_from_param(params["type"])
    page = page_number(params["page"])

    with {:ok, sandbox} <- sandbox(repository, params["sandbox"]) do
      rows =
        repository.list(
          %{limit: @page_size + 1, offset: (page - 1) * @page_size}
          |> put_if(:kind, kind)
          |> put_if(:sandbox_id, sandbox && sandbox.id)
        )

      {:ok,
       %{
         entries: Enum.take(rows, @page_size),
         kind: kind,
         sandbox: sandbox,
         page: page,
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

  defp page_number(value) when is_binary(value) do
    case Integer.parse(value) do
      {page, ""} when page in 1..10_000 -> page
      _invalid -> 1
    end
  end

  defp page_number(_value), do: 1

  defp put_if(map, _key, nil), do: map
  defp put_if(map, key, value), do: Map.put(map, key, value)
end
