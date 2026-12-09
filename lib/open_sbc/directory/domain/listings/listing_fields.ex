defmodule OpenSbc.Directory.Domain.Listings.ListingFields do
  @moduledoc false

  alias OpenSbc.Directory.Domain.{Naming, SandboxSummary}
  alias OpenSbc.Input.Domain.Text

  @dimensions ["3D", "2D"]
  @access_stages ["Open", "Beta", "Alpha", "Closed sign-ups"]
  @website_status_suggestions ["Online", "In development", "Offline"]
  @client_status_suggestions [
    "Windows",
    "Windows, macOS, Linux",
    "Browser",
    "Android",
    "In development",
    "Planned",
    "Unknown"
  ]

  @name_max 100
  @url_max 2048
  @status_max 100
  @invite_max 200
  @tags_input_max 300
  @tags_max 8
  @tag_max 24
  @description_max 2000

  defstruct [
    :name,
    :website_url,
    :discord_invite,
    :community_url,
    :description,
    :tags,
    website_status: "Unknown",
    client_status: "Unknown",
    dimension: "3D",
    access_stage: "Open"
  ]

  @type t :: %__MODULE__{
          name: String.t(),
          website_url: String.t() | nil,
          website_status: String.t(),
          client_status: String.t(),
          dimension: String.t(),
          access_stage: String.t(),
          discord_invite: String.t() | nil,
          community_url: String.t() | nil,
          description: String.t() | nil,
          tags: String.t() | nil
        }

  @spec dimensions() :: [String.t()]
  def dimensions, do: @dimensions

  @spec access_stages() :: [String.t()]
  def access_stages, do: @access_stages

  @spec website_status_suggestions() :: [String.t()]
  def website_status_suggestions, do: @website_status_suggestions

  @spec client_status_suggestions() :: [String.t()]
  def client_status_suggestions, do: @client_status_suggestions

  @spec parse(map()) :: {:ok, t()} | {:error, {:invalid, [{atom(), String.t()}]}}
  def parse(params) when is_map(params) do
    results = [
      name: name(params),
      website_url: url(params, "website_url", "the website address"),
      website_status: status(params, "website_status", "the website status"),
      client_status: status(params, "client_status", "the client status"),
      discord_invite: discord_invite(params),
      community_url: url(params, "community_url", "the community link"),
      tags: tags(params),
      description: description(params),
      dimension: {:ok, choice(params, "dimension", @dimensions)},
      access_stage: {:ok, choice(params, "access_stage", @access_stages)}
    ]

    case for({field, {:error, message}} <- results, do: {field, message}) do
      [] -> {:ok, struct!(__MODULE__, for({field, {:ok, value}} <- results, do: {field, value}))}
      errors -> {:error, {:invalid, errors}}
    end
  end

  @spec from_summary(SandboxSummary.t()) :: t()
  def from_summary(%SandboxSummary{} = sandbox) do
    %__MODULE__{
      name: sandbox.name,
      website_url: sandbox.website_url,
      website_status: sandbox.website_status,
      client_status: sandbox.client_status,
      dimension: sandbox.dimension,
      access_stage: sandbox.access_stage,
      discord_invite: sandbox.discord_invite,
      community_url: sandbox.community_url,
      description: sandbox.description,
      tags: join_tags(sandbox.tags)
    }
  end

  @spec to_attributes(t()) :: map()
  def to_attributes(%__MODULE__{} = fields), do: Map.from_struct(fields)

  defp name(params) do
    with {:ok, value} <- line(params, "name", @name_max, "the name") do
      if value == "", do: {:error, "Enter the name of the sandbox."}, else: {:ok, value}
    end
  end

  defp url(params, key, label) do
    with {:ok, value} <- line(params, key, @url_max, label) do
      normalise_url(value, label)
    end
  end

  defp normalise_url("", _label), do: {:ok, nil}

  defp normalise_url(value, label) do
    with {:ok, %URI{scheme: scheme, host: host} = uri} when scheme in ["http", "https"] <-
           URI.new(value),
         true <- is_binary(host) and host != "",
         normalised = URI.to_string(%{uri | host: String.downcase(host)}),
         true <- Text.code_points(normalised) <= @url_max do
      {:ok, normalised}
    else
      _invalid -> {:error, "Enter #{label} starting with http:// or https://."}
    end
  end

  defp status(params, key, label) do
    with {:ok, value} <- line(params, key, @status_max, label) do
      {:ok, if(value == "", do: "Unknown", else: value)}
    end
  end

  defp discord_invite(params) do
    with {:ok, value} <- line(params, "discord_invite", @invite_max, "the Discord invite") do
      cond do
        value == "" -> {:ok, nil}
        code = Naming.discord_invite_code(value) -> {:ok, code}
        true -> {:error, "Enter a Discord invite code with letters, digits or dashes."}
      end
    end
  end

  defp tags(params) do
    with {:ok, value} <- line(params, "tags", @tags_input_max, "the tags") do
      tags =
        value
        |> String.split(",")
        |> Enum.map(&Text.line/1)
        |> Enum.reject(&(&1 == ""))
        |> Enum.uniq_by(&String.downcase/1)

      cond do
        length(tags) > @tags_max -> {:error, "Use at most #{@tags_max} tags."}
        Enum.any?(tags, &Text.too_long?(&1, @tag_max)) -> too_long_tag()
        true -> {:ok, join_tags(tags)}
      end
    end
  end

  defp too_long_tag, do: {:error, "Keep each tag to #{@tag_max} characters or fewer."}

  defp description(params) do
    case Text.fetch(params, "description") do
      {:ok, raw} ->
        value = Text.text(raw)

        cond do
          value == "" ->
            {:ok, nil}

          Text.too_long?(value, @description_max) ->
            too_long(@description_max, "the description")

          true ->
            {:ok, value}
        end

      :error ->
        not_text("the description")
    end
  end

  defp choice(params, key, [default | _rest] = allowed) do
    value = Map.get(params, key)
    if value in allowed, do: value, else: default
  end

  defp line(params, key, max, label) do
    case Text.fetch(params, key) do
      {:ok, raw} ->
        value = Text.line(raw)
        if Text.too_long?(value, max), do: too_long(max, label), else: {:ok, value}

      :error ->
        not_text(label)
    end
  end

  defp too_long(max, label), do: {:error, "Use #{max} characters or fewer for #{label}."}

  defp not_text(label), do: {:error, "Enter text for #{label}."}

  defp join_tags([]), do: nil
  defp join_tags(tags), do: Enum.join(tags, ", ")
end
