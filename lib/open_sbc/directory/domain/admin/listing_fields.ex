defmodule OpenSbc.Directory.Domain.Admin.ListingFields do
  @moduledoc false

  alias OpenSbc.Directory.Domain.Naming
  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Site.Domain.Admin.Input

  @access_stages ["Open", "Beta", "Alpha", "Closed sign-ups"]
  @notices ["none", "featured", "caution", "critical"]
  @dimensions ["3D", "2D"]
  @max_tags 8
  @max_tag_length 24

  @fields [
    :name,
    :website_url,
    :website_status,
    :client_status,
    :dimension,
    :access_stage,
    :discord_invite,
    :community_url,
    :description,
    :tags,
    :notice,
    :community_notice,
    :published,
    :locked
  ]

  @type errors :: [{atom(), String.t()}]

  @spec access_stages() :: [String.t()]
  def access_stages, do: @access_stages

  @spec notices() :: [String.t()]
  def notices, do: @notices

  @spec dimensions() :: [String.t()]
  def dimensions, do: @dimensions

  @spec notice_options() :: [{String.t(), String.t()}]
  def notice_options do
    [{"None", "none"}, {"Featured", "featured"}, {"Caution", "caution"}, {"Critical", "critical"}]
  end

  @spec notice_label(String.t()) :: String.t()
  def notice_label("featured"), do: "Featured"
  def notice_label("caution"), do: "Caution"
  def notice_label("critical"), do: "Critical"
  def notice_label(_notice), do: "None"

  @spec website_status_suggestions() :: [String.t()]
  def website_status_suggestions, do: ["Online", "In development", "Offline"]

  @spec client_status_suggestions() :: [String.t()]
  def client_status_suggestions do
    [
      "Windows",
      "Windows, macOS, Linux",
      "Browser",
      "Android",
      "In development",
      "Planned",
      "Unknown"
    ]
  end

  @spec new_params() :: map()
  def new_params do
    %{
      "name" => "",
      "website_url" => "",
      "website_status" => "",
      "client_status" => "",
      "dimension" => "3D",
      "access_stage" => "Open",
      "discord_invite" => "",
      "community_url" => "",
      "description" => "",
      "tags" => "",
      "notice" => "none",
      "community_notice" => "",
      "published" => true,
      "locked" => false
    }
  end

  @spec to_params(map()) :: map()
  def to_params(sandbox) do
    Map.new(@fields, fn field -> {Atom.to_string(field), Map.get(sandbox, field)} end)
  end

  @spec parse(map()) :: {:ok, map()} | {:error, {:invalid, errors()}}
  def parse(params) when is_map(params) do
    {attrs, errors} =
      {%{}, []}
      |> name(params)
      |> web_address(params, :website_url)
      |> status(params, :website_status)
      |> status(params, :client_status)
      |> discord_invite(params)
      |> web_address(params, :community_url)
      |> text(params, :description, 2000)
      |> tags(params)
      |> text(params, :community_notice, 5000)
      |> choice(params, :dimension, @dimensions, "3D")
      |> choice(params, :access_stage, @access_stages, "Open")
      |> choice(params, :notice, @notices, "none")
      |> flag(params, :published)
      |> flag(params, :locked)

    case errors do
      [] -> {:ok, attrs}
      _errors -> {:error, {:invalid, Enum.reverse(errors)}}
    end
  end

  defp name({attrs, errors}, params) do
    value = Text.line(Map.get(params, "name"))

    cond do
      value == "" -> {attrs, [{:name, "Enter a name."} | errors]}
      Text.too_long?(value, 100) -> {attrs, [{:name, Text.too_long_message(100)} | errors]}
      true -> {Map.put(attrs, :name, value), errors}
    end
  end

  defp web_address({attrs, errors}, params, field) do
    value = Text.line(Map.get(params, Atom.to_string(field)))

    cond do
      value == "" ->
        {Map.put(attrs, field, nil), errors}

      Text.too_long?(value, 2048) ->
        {attrs, [{field, Text.too_long_message(2048)} | errors]}

      Text.web_address(value) == :error ->
        {attrs, [{field, Text.web_address_message()} | errors]}

      true ->
        {Map.put(attrs, field, value), errors}
    end
  end

  defp status({attrs, errors}, params, field) do
    value = Text.line(Map.get(params, Atom.to_string(field)))

    cond do
      value == "" -> {Map.put(attrs, field, "Unknown"), errors}
      Text.too_long?(value, 100) -> {attrs, [{field, Text.too_long_message(100)} | errors]}
      true -> {Map.put(attrs, field, value), errors}
    end
  end

  defp discord_invite({attrs, errors}, params) do
    value = Text.line(Map.get(params, "discord_invite"))

    cond do
      value == "" ->
        {Map.put(attrs, :discord_invite, nil), errors}

      Text.too_long?(value, 200) ->
        {attrs, [{:discord_invite, Text.too_long_message(200)} | errors]}

      code = Naming.discord_invite_code(value) ->
        {Map.put(attrs, :discord_invite, code), errors}

      true ->
        {attrs,
         [
           {:discord_invite, "Enter a Discord invite code with letters, digits or dashes."}
           | errors
         ]}
    end
  end

  defp text({attrs, errors}, params, field, max) do
    value = Text.text(Map.get(params, Atom.to_string(field)))

    cond do
      value == "" -> {Map.put(attrs, field, nil), errors}
      Text.too_long?(value, max) -> {attrs, [{field, Text.too_long_message(max)} | errors]}
      true -> {Map.put(attrs, field, value), errors}
    end
  end

  defp tags({attrs, errors}, params) do
    raw = Map.get(params, "tags")
    list = split_tags(raw)

    cond do
      Text.too_long?(Text.line(raw), 300) ->
        {attrs, [{:tags, Text.too_long_message(300)} | errors]}

      length(list) > @max_tags ->
        {attrs, [{:tags, "Use #{@max_tags} tags or fewer."} | errors]}

      Enum.any?(list, &Text.too_long?(&1, @max_tag_length)) ->
        {attrs, [{:tags, "Keep each tag to #{@max_tag_length} characters or fewer."} | errors]}

      list == [] ->
        {Map.put(attrs, :tags, nil), errors}

      true ->
        {Map.put(attrs, :tags, Enum.join(list, ", ")), errors}
    end
  end

  defp split_tags(raw) when is_binary(raw) do
    raw
    |> String.split([",", "\n"])
    |> Enum.map(&Text.line/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq_by(&String.downcase/1)
  end

  defp split_tags(_raw), do: []

  defp choice({attrs, errors}, params, field, allowed, default) do
    value = Input.choice(Map.get(params, Atom.to_string(field)), allowed, default)
    {Map.put(attrs, field, value), errors}
  end

  defp flag({attrs, errors}, params, field) do
    {Map.put(attrs, field, Input.flag(Map.get(params, Atom.to_string(field)))), errors}
  end
end
