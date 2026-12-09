defmodule OpenSbc.Site.Infrastructure.CompiledNewsCatalogue do
  @moduledoc false

  @behaviour OpenSbc.Site.Application.NewsCatalogue

  alias OpenSbc.Site.Domain.NewsPost

  @news_directory Path.expand("../../../../priv/content/news", __DIR__)
  @news_paths @news_directory |> Path.join("*.md") |> Path.wildcard() |> Enum.sort()
  @news_paths_digest @news_paths |> :erlang.term_to_binary() |> :erlang.md5()

  for path <- @news_paths do
    @external_resource path
  end

  @news_posts @news_paths
              |> Enum.map(fn path ->
                case NewsPost.parse(Path.basename(path), File.read!(path)) do
                  {:ok, post} ->
                    post

                  {:error, reason} ->
                    raise CompileError,
                      description: "news post #{Path.basename(path)}: #{reason}"
                end
              end)
              |> NewsPost.newest_first()

  @duplicate_slugs @news_posts
                   |> Enum.frequencies_by(& &1.slug)
                   |> Enum.filter(fn {_slug, count} -> count > 1 end)
                   |> Enum.map(fn {slug, _count} -> slug end)

  if @duplicate_slugs != [] do
    raise CompileError,
      description: "news posts share a short name: #{Enum.join(@duplicate_slugs, ", ")}"
  end

  def __mix_recompile__? do
    current_paths = @news_directory |> Path.join("*.md") |> Path.wildcard() |> Enum.sort()
    :erlang.md5(:erlang.term_to_binary(current_paths)) != @news_paths_digest
  end

  @impl true
  def all, do: @news_posts

  @impl true
  def fetch(slug), do: @news_posts |> Enum.find(&(&1.slug == slug)) |> found()

  defp found(nil), do: {:error, :not_found}
  defp found(post), do: {:ok, post}
end
