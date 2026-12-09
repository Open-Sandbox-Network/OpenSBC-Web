defmodule OpenSbc.Community.Application.Comments.ListSandboxComments do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.Comments.CommentRepository
  alias OpenSbc.Directory.Domain.{CommentRules, SandboxSummary}

  @page_size 20
  @max_page 10_000

  @type entry :: %{
          id: pos_integer(),
          body: String.t(),
          at: DateTime.t(),
          author_id: pos_integer(),
          username: String.t(),
          display_name: String.t() | nil,
          avatar_file: String.t() | nil,
          by_owner: boolean(),
          can_remove: boolean()
        }

  @type result :: %{
          entries: [entry()],
          page: pos_integer(),
          has_next: boolean(),
          total: non_neg_integer()
        }

  @spec call(SandboxSummary.t(), Viewer.t() | nil, pos_integer()) :: {:ok, result()}
  def call(%SandboxSummary{} = summary, viewer, page) do
    page = if is_integer(page) and page >= 1, do: min(page, @max_page), else: 1
    repository = CommentRepository.impl()
    rows = repository.page(summary.id, (page - 1) * @page_size, @page_size + 1)
    viewer_id = if is_struct(viewer, Viewer), do: viewer.id
    owner_id = SandboxSummary.active_owner_id(summary)

    entries =
      rows
      |> Enum.take(@page_size)
      |> Enum.map(fn row ->
        Map.merge(row, %{
          by_owner: owner_id != nil and row.author_id == owner_id,
          can_remove: CommentRules.can_remove?(summary, viewer_id, row.author_id)
        })
      end)

    {:ok,
     %{
       entries: entries,
       page: page,
       has_next: length(rows) > @page_size,
       total: repository.count(summary.id)
     }}
  end
end
