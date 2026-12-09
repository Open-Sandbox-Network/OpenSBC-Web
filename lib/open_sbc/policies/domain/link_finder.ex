defmodule OpenSbc.Policies.Domain.LinkFinder do
  @moduledoc false

  alias OpenSbc.Policies.Domain.PolicyKind

  @anchor ~r{<a\b[^>]*\bhref\s*=\s*["']([^"'#][^"']*)["'][^>]*>(.*?)</a\s*>}is
  @tag ~r{<[^>]+>}

  @spec find(String.t(), String.t()) :: %{PolicyKind.t() => String.t() | nil}
  def find(html, page_url) do
    links =
      @anchor
      |> Regex.scan(html, capture: :all_but_first)
      |> Enum.map(fn [href, inner] -> {absolute(href, page_url), label(inner)} end)
      |> Enum.reject(fn {link, _text} -> is_nil(link) end)

    Map.new(PolicyKind.all(), fn kind -> {kind, best(links, kind)} end)
  end

  @spec guesses(PolicyKind.t(), String.t()) :: [String.t()]
  def guesses(kind, page_url) do
    kind
    |> PolicyKind.guessed_paths()
    |> Enum.map(&absolute(&1, page_url))
    |> Enum.reject(&is_nil/1)
    |> Enum.map(fn {url, _same_site} -> url end)
  end

  defp best(links, kind) do
    links
    |> Enum.map(fn {{url, same_site}, text} -> {score(kind, text, url, same_site), url} end)
    |> Enum.filter(fn {score, _url} -> score > 0 end)
    |> Enum.max_by(fn {score, _url} -> score end, fn -> nil end)
    |> case do
      nil -> nil
      {_score, url} -> url
    end
  end

  defp score(kind, text, url, true), do: PolicyKind.link_score(kind, text, url)

  defp score(kind, text, url, false) do
    score = PolicyKind.link_score(kind, text, url)
    if score >= 2, do: score, else: 0
  end

  defp label(inner) do
    inner
    |> String.replace(@tag, " ")
    |> String.replace(~r/\s+/u, " ")
    |> String.trim()
  end

  defp absolute(href, page_url) do
    with {:ok, base} <- URI.new(page_url),
         {:ok, link} <- URI.new(String.trim(href)),
         %URI{scheme: scheme, host: host} = merged
         when scheme in ["http", "https"] and is_binary(host) <- URI.merge(base, link) do
      {URI.to_string(%{merged | fragment: nil}), same_site?(host, base.host)}
    else
      _invalid -> nil
    end
  end

  defp same_site?(host, base_host) do
    root = fn name -> name |> String.split(".") |> Enum.take(-2) |> Enum.join(".") end
    root.(String.downcase(host)) == root.(String.downcase(base_host || ""))
  end
end
