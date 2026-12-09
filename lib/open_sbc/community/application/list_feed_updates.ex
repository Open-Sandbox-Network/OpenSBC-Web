defmodule OpenSbc.Community.Application.ListFeedUpdates do
  @moduledoc false

  alias OpenSbc.Community.Application.UpdateRepository
  alias OpenSbc.Community.Domain.Update
  alias OpenSbc.Input.Domain.Excerpt

  @limit 50
  @summary_length 400

  @type item :: %{
          id: pos_integer(),
          title: String.t(),
          sandbox_name: String.t(),
          sandbox_slug: String.t(),
          creator: String.t(),
          published_at: DateTime.t(),
          summary: String.t()
        }

  @spec call() :: [item()]
  def call do
    for update <- UpdateRepository.impl().feed(@limit) do
      %{
        id: update.id,
        title: update.title,
        sandbox_name: update.sandbox_name,
        sandbox_slug: update.sandbox_slug,
        creator: creator(update),
        published_at: Update.shown_at(update),
        summary:
          update.sandbox_name <> ": " <> Excerpt.from_markdown(update.content, @summary_length)
      }
    end
  end

  defp creator(%{author_display_name: name}) when is_binary(name) and name != "", do: name
  defp creator(%{author_username: username}), do: "@" <> username
end
