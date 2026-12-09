defmodule OpenSbc.Policies.Application.ScanSandboxPolicies do
  @moduledoc false

  alias OpenSbc.Input.Domain.HtmlText
  alias OpenSbc.Policies.Application.{PageFetcher, PolicyRepository}
  alias OpenSbc.Policies.Domain.{LinkFinder, PolicyKind, PolicySource, PolicyVersion, TextDiff}
  alias OpenSbc.Records.Application.AppendEntry

  @fetch_timeout_ms 15_000

  @type outcome :: :unchanged | :first | :changed | :not_found

  @spec call(PolicyRepository.site(), DateTime.t()) :: %{PolicyKind.t() => outcome()}
  def call(site, %DateTime{} = now) do
    repository = PolicyRepository.impl()
    homepage = fn -> fetch_homepage(site.website_url) end

    {outcomes, _homepage} =
      Enum.map_reduce(PolicyKind.all(), nil, fn kind, cached ->
        source =
          repository.source(site.sandbox_id, kind) || PolicySource.new(site.sandbox_id, kind)

        {candidates, cached} = candidates(source, site.website_url, cached, homepage)
        {scan(repository, source, candidates, now), cached}
      end)

    Map.new(Enum.zip(PolicyKind.all(), outcomes))
  end

  defp candidates(%PolicySource{manual: true, url: url}, _website, cached, _homepage)
       when is_binary(url),
       do: {[url], cached}

  defp candidates(source, website, cached, homepage) do
    links = cached || homepage.()
    found = Map.get(links, source.kind)

    list =
      [source.url, found | LinkFinder.guesses(source.kind, website)]
      |> Enum.reject(&is_nil/1)
      |> Enum.uniq()

    {list, links}
  end

  defp fetch_homepage(website) do
    case PageFetcher.impl().fetch(website, @fetch_timeout_ms) do
      {:ok, page} -> LinkFinder.find(page.body, page.url)
      {:error, _failure} -> %{}
    end
  end

  defp scan(repository, source, candidates, now) do
    case Enum.find_value(candidates, &policy_text(&1, source.kind)) do
      nil ->
        repository.save_source(%{source | status: :not_found, last_checked_at: now})
        :not_found

      {url, text} ->
        record(repository, %{source | url: url, status: :found, last_checked_at: now}, text, now)
    end
  end

  defp policy_text(url, kind) do
    with {:ok, page} <- PageFetcher.impl().fetch(url, @fetch_timeout_ms),
         text = page.body |> HtmlText.main_content() |> PolicyVersion.clip(),
         true <- PolicyKind.looks_like?(kind, text) do
      {page.url, text}
    else
      _rejected -> nil
    end
  end

  defp record(repository, source, text, now) do
    digest = TextDiff.digest(text)
    saved = repository.save_source(source)
    latest = saved.id && repository.latest_version(saved.id)

    cond do
      latest && latest.digest == digest ->
        :unchanged

      true ->
        repository.add_version(%PolicyVersion{
          source_id: saved.id,
          sandbox_id: saved.sandbox_id,
          kind: saved.kind,
          url: saved.url,
          text: text,
          digest: digest,
          captured_at: DateTime.truncate(now, :second)
        })

        if latest do
          repository.save_source(%{saved | last_changed_at: now})
          log_change(saved, latest.digest, digest, now)
          :changed
        else
          :first
        end
    end
  end

  defp log_change(source, previous_digest, digest, now) do
    {:ok, _entry} =
      AppendEntry.call(
        source.sandbox_id,
        %{
          kind: :policy_change,
          title: "#{PolicyKind.label(source.kind)} changed",
          body:
            "OpenSBC detected a new version of this sandbox's #{String.downcase(PolicyKind.label(source.kind))} on #{Calendar.strftime(now, "%-d %b %Y")}.\n\n" <>
              "Previous version SHA-256: `#{previous_digest}`\n\nNew version SHA-256: `#{digest}`",
          occurred_on: DateTime.to_date(now),
          corrects_sequence: nil,
          signers: []
        },
        now
      )
  end
end
