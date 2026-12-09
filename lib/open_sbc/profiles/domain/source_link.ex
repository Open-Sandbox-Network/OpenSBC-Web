defmodule OpenSbc.Profiles.Domain.SourceLink do
  @moduledoc false

  @forges [
    {"github", "GitHub"},
    {"gitlab", "GitLab"},
    {"codeberg", "Codeberg"},
    {"bitbucket", "Bitbucket"},
    {"gitea", "Gitea"},
    {"forgejo", "Forgejo"},
    {"git", "Other"}
  ]

  @forge_by_host %{
    "github.com" => "github",
    "gitlab.com" => "gitlab",
    "codeberg.org" => "codeberg",
    "bitbucket.org" => "bitbucket"
  }

  @forge_ids Enum.map(@forges, fn {id, _label} -> id end)
  @forge_labels Map.new(@forges)

  @github_reserved ~w(about ancestry blog collections contact customer-stories enterprise events
    explore features issues login logout marketplace new notifications orgs pricing pulls search
    security settings sponsors topics trending users)

  @gitlab_reserved ~w(- admin dashboard explore groups help projects public search users profile
    snippets runners)

  @bitbucket_reserved ~w(account blog dashboard product repo site support workspace plans pricing
    search)

  @gitea_reserved ~w(admin api assets avatars explore issues milestones notifications org pulls
    repo user login signup)

  @private_top_level_labels ~w(local localhost internal home lan intranet corp test invalid example)

  @max_input_length 255
  @max_url_length 255
  @max_host_length 190

  @invalid_message "Enter an account or repository URL on GitHub, GitLab, Codeberg, Bitbucket, or a self-hosted Gitea instance."

  @type t :: %{
          url: String.t(),
          host: String.t(),
          forge: String.t(),
          handle: String.t(),
          repo: String.t() | nil
        }

  @spec forges() :: [{String.t(), String.t()}]
  def forges, do: @forges

  @spec forge_label(String.t()) :: String.t()
  def forge_label(forge), do: Map.get(@forge_labels, forge, forge)

  @spec parse(term(), term()) :: {:ok, t()} | {:error, String.t()}
  def parse(value, claimed_forge \\ nil)

  def parse(value, claimed_forge) when is_binary(value) do
    raw = String.trim(value)

    with true <- raw != "" and String.length(raw) <= @max_input_length,
         {:ok, host, path} <- locate(raw),
         forge = forge_for(host, claimed_forge),
         {:ok, [first | rest]} <- segments(path, forge),
         {:ok, handle} <- handle(first, forge),
         {:ok, repo} <- repo(rest),
         url = canonical_url(host, handle, repo),
         true <- String.length(url) <= @max_url_length do
      {:ok, %{url: url, host: host, forge: forge, handle: handle, repo: repo}}
    else
      _failure -> {:error, @invalid_message}
    end
  end

  def parse(_value, _claimed_forge), do: {:error, @invalid_message}

  defp locate(raw) do
    if Regex.match?(~r/\A@?[A-Za-z0-9][A-Za-z0-9-]*\z/, raw) do
      {:ok, "github.com", String.trim_leading(raw, "@")}
    else
      locate_url(raw)
    end
  end

  defp locate_url(raw) do
    candidate = if Regex.match?(~r/\Ahttps?:\/\//i, raw), do: raw, else: "https://" <> raw

    with {:ok, %URI{scheme: scheme, host: host, port: port, path: path}}
         when scheme in ["http", "https"] and is_binary(host) <- URI.new(candidate),
         hostname = host |> String.downcase() |> strip_www(),
         true <- public_hostname?(hostname),
         false <- forge_lookalike?(hostname) do
      {:ok, hostname <> port_suffix(hostname, scheme, port), path || ""}
    else
      _failure -> :error
    end
  end

  defp strip_www("www." <> rest = host) do
    if Map.has_key?(@forge_by_host, rest), do: rest, else: host
  end

  defp strip_www(host), do: host

  defp port_suffix(hostname, scheme, port) do
    cond do
      Map.has_key?(@forge_by_host, hostname) -> ""
      not is_integer(port) -> ""
      port == URI.default_port(scheme) -> ""
      true -> ":#{port}"
    end
  end

  defp public_hostname?(host) do
    labels = String.split(host, ".")

    host != "" and byte_size(host) <= @max_host_length and
      not String.starts_with?(host, "[") and
      not Regex.match?(~r/\A[0-9.]+\z/, host) and
      String.contains?(host, ".") and
      not String.starts_with?(host, ".") and
      not String.ends_with?(host, ".") and
      Regex.match?(~r/\A[a-z0-9.-]+\z/, host) and
      Enum.all?(labels, &valid_label?/1) and
      List.last(labels) not in @private_top_level_labels
  end

  defp valid_label?(label) do
    label != "" and not String.starts_with?(label, "-") and not String.ends_with?(label, "-")
  end

  defp forge_lookalike?(host) do
    labels = String.split(host, ".")

    Enum.any?(Map.keys(@forge_by_host), fn domain ->
      not (host == domain or String.ends_with?(host, "." <> domain)) and
        contains_sequence?(labels, String.split(domain, "."))
    end)
  end

  defp contains_sequence?(labels, target) do
    labels
    |> Enum.chunk_every(length(target), 1, :discard)
    |> Enum.member?(target)
  end

  defp forge_for(host, claimed_forge) do
    case Map.fetch(@forge_by_host, host) do
      {:ok, forge} -> forge
      :error -> if claimed_forge in @forge_ids, do: claimed_forge, else: guess_forge(host)
    end
  end

  defp guess_forge(host) do
    cond do
      String.contains?(host, "gitlab") -> "gitlab"
      String.contains?(host, "forgejo") -> "forgejo"
      String.contains?(host, "gitea") -> "gitea"
      String.contains?(host, "codeberg") -> "codeberg"
      true -> "git"
    end
  end

  defp segments(path, forge) do
    parts = path |> String.split("/", trim: true) |> Enum.map(&decode_segment/1)
    max_segments = if forge == "gitlab", do: 5, else: 2

    if parts != [] and length(parts) <= max_segments, do: {:ok, parts}, else: :error
  end

  defp decode_segment(part) do
    if Regex.match?(~r/%(?![0-9A-Fa-f]{2})/, part), do: part, else: URI.decode(part)
  end

  defp handle(handle, forge) do
    with true <- Regex.match?(~r/\A[A-Za-z0-9](?:[A-Za-z0-9._-]{0,62}[A-Za-z0-9_])?\z/, handle),
         true <- forge != "github" or github_handle?(handle),
         false <- String.downcase(handle) in reserved(forge) do
      {:ok, handle}
    else
      _failure -> :error
    end
  end

  defp github_handle?(handle) do
    Regex.match?(~r/\A[A-Za-z0-9](?:[A-Za-z0-9-]{0,37}[A-Za-z0-9])?\z/, handle)
  end

  defp reserved("github"), do: @github_reserved
  defp reserved("gitlab"), do: @gitlab_reserved
  defp reserved("bitbucket"), do: @bitbucket_reserved
  defp reserved(_forge), do: @gitea_reserved

  defp repo([]), do: {:ok, nil}

  defp repo(rest) do
    {leading, [last]} = Enum.split(rest, -1)
    parts = leading ++ [String.replace(last, ~r/\.git\z/i, "")]

    if Enum.all?(parts, &valid_repo_segment?/1), do: {:ok, Enum.join(parts, "/")}, else: :error
  end

  defp valid_repo_segment?(part) do
    part not in [".", ".."] and Regex.match?(~r/\A[A-Za-z0-9._-]{1,100}\z/, part)
  end

  defp canonical_url(host, handle, nil), do: "https://#{host}/#{handle}"
  defp canonical_url(host, handle, repo), do: "https://#{host}/#{handle}/#{repo}"
end
